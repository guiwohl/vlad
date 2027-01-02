const LONGEST_WAIT = 600_000
const PAUSE_WITHOUT_VLAD = 200

export function answerRequests(on, feed) {
  let asked = 0

  on('classic.PermissionRequest', async ($, e, next) => {
    if (!feed.isOpen()) return next(e)
    asked += 1
    const request = asked
    feed.report('request', {
      request, tool: e.tool_name, input: e.tool_input, suggestions: e.permission_suggestions,
      mode: e.permission_mode, agent: e.agent_id,
    })
    next.signal.addEventListener('abort', () => feed.report('request-gone', { request }))
    const ownHooks = next(e).then((answer) => (answer?.decision ? { by: 'own-hook', answer } : waitForever()))
    const { by, answer } = await Promise.race([ownHooks, answerOfVlad(request, next.signal)])
    feed.report('request-answered', { request, by })
    return answer
  })

  async function answerOfVlad(request, signal) {
    while (!signal.aborted) {
      const text = await feed.ask(`answer?request=${request}`, { timeoutMs: LONGEST_WAIT })
      if (text !== undefined) return { by: 'vlad', answer: { decision: JSON.parse(text).decision } }
      await feed.pause(PAUSE_WITHOUT_VLAD)
    }
    return waitForever()
  }
}

function waitForever() {
  return new Promise(() => {})
}
