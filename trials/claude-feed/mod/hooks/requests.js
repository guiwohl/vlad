const LONGEST_WAIT = 600_000
const PAUSE_WITHOUT_VLAD = 200

export function answerRequests(on, feed, remarks, settling) {
  const asking = []
  const open = new Map()
  settling.settle = settle
  let asked = 0

  on('tool.check', async ($, e, next) => {
    const verdict = await next(e)
    feed.report('tool-check', {
      call: e.tool_use_id, tool: e.tool, agent: e.agentId, decision: verdict.decision, reason: verdict.reason,
    })
    if (verdict.decision === 'ask' && e.tool_use_id) asking.push({ call: e.tool_use_id, tool: e.tool, input: JSON.stringify(e.input) })
    return verdict
  })

  on('classic.PermissionRequest', async ($, e, next) => {
    if (!feed.isOpen()) return next(e)
    asked += 1
    const request = asked
    const call = callAskedFor(e.tool_name, JSON.stringify(e.tool_input))
    feed.report('request', {
      request, call, tool: e.tool_name, input: e.tool_input, suggestions: e.permission_suggestions,
      mode: e.permission_mode, agent: e.agent_id,
    })
    const settledElsewhere = new Promise((resolve) => {
      open.set(request, { call, settle: () => resolve({ by: 'terminal', answer: {} }) })
    })
    next.signal.addEventListener('abort', () => open.get(request)?.settle())
    const ownHooks = next(e).then((answer) => (answer?.decision ? { by: 'own-hook', answer } : waitForever()))
    const { by, answer, remark } = await Promise.race([
      ownHooks, settledElsewhere, answerOfVlad(request, next.signal),
    ])
    open.delete(request)
    if (remark && call) remarks.set(call, remark)
    feed.report('request-answered', { request, call, by })
    return answer
  })

  on('tool.run', ($, e, next) => {
    settle(e.tool_use_id)
    feed.report('tool-running', { call: e.tool_use_id, tool: e.tool, agent: e.agentId })
    return next(e)
  })

  function settle(call) {
    for (const request of open.values()) if (request.call === call) request.settle()
  }

  function callAskedFor(tool, input) {
    const exact = asking.findIndex((ask) => ask.tool === tool && ask.input === input)
    const index = exact >= 0 ? exact : asking.findIndex((ask) => ask.tool === tool)
    return index >= 0 ? asking.splice(index, 1)[0].call : undefined
  }

  async function answerOfVlad(request, signal) {
    while (!signal.aborted) {
      const text = await feed.ask(`answer?request=${request}`, { timeoutMs: LONGEST_WAIT })
      if (text !== undefined) {
        const { decision, remark } = JSON.parse(text)
        return { by: 'vlad', answer: { decision }, remark }
      }
      await feed.pause(PAUSE_WITHOUT_VLAD)
    }
    return waitForever()
  }
}

function waitForever() {
  return new Promise(() => {})
}
