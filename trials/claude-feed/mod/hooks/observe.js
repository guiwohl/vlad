const TOLD_ELSEWHERE = new Set([
  'PreToolUse', 'PostToolUse', 'PostToolUseFailure', 'PostToolBatch', 'PermissionRequest', 'MessageDisplay',
])

export function observe(on, feed, session) {
  on('turn.start', ($, e, next) => {
    if (e.agentId === undefined) session.turn = e.turnId
    feed.report('turn-start', { turn: e.turnId, agent: e.agentId, text: e.text })
    return next(e)
  })

  on('turn.step', async function* ($, e, next) {
    const place = { turn: e.turnId, step: e.index, agent: e.agentId }
    feed.report('step-start', { ...place, model: e.model, effort: e.effort })
    const response = next(e)
    while (true) {
      const { done, value } = await response.next()
      if (done) {
        feed.report('step-end', { ...place, stop: value.stopReason, usage: value.usage })
        return value
      }
      const piece = pieceOf(value)
      if (piece) feed.report('piece', { ...place, ...piece })
      yield value
    }
  })

  on('turn.complete', async ($, e, next) => {
    if (e.agentId === undefined) session.turn = undefined
    feed.report('turn-end', {
      turn: e.turnId, agent: e.agentId, reason: e.reason, duration: e.durationMs, answer: e.answer, usage: e.usage,
    })
    const ended = await next(e)
    if (e.agentId === undefined) feed.report('usage', { usage: await $.session.usage() })
    return ended
  })

  on('session.append', async ($, e, next) => {
    const kept = await next(e)
    feed.report('row', { door: e.door, origin: e.origin, row: e.uuid, agent: e.agentId, message: e.message })
    return kept
  })

  on('tool.check', async ($, e, next) => {
    const verdict = await next(e)
    feed.report('tool-check', {
      call: e.tool_use_id, tool: e.tool, input: e.input, agent: e.agentId, decision: verdict.decision, reason: verdict.reason,
    })
    return verdict
  })

  on('tool.call', async ($, e, next) => {
    const { tool, tool_use_id: call, agentId: agent, ...input } = e
    feed.report('tool-start', { call, tool, agent, input })
    const answer = await next(e)
    feed.report('tool-end', {
      call, tool, agent, result: answer.result, text: answer.text, failed: answer.isError === true, denied: answer.deny,
    })
    return answer
  })

  on('agent.spawn', async ($, e, next) => {
    const spawned = await next(e)
    feed.report('agent', {
      call: e.tool_use_id, agent: spawned.agentId, parent: e.parentAgentId, description: e.description,
      type: e.subagentType, background: e.background, prompt: e.prompt,
    })
    return spawned
  })

  on('agent.report', ($, e, next) => {
    feed.report('agent-report', { agent: e.agentId, status: e.status, text: e.text })
    return next(e)
  })

  on('session.state', ($, e, next) => {
    feed.report('state', { status: e.status, waitingFor: e.waitingFor })
    return next(e)
  })

  on('prompt.change', ($, e, next) => {
    feed.report('draft', { text: e.text, cursor: e.cursor, origin: e.origin })
    return next(e)
  })

  on('ui.render', { component: 'PromptHint' }, ($, e, next) => {
    feed.report('hint', { hint: e.props.hint, working: e.props.isWorking })
    return next(e)
  })

  on('command.run', async ($, e, next) => {
    feed.report('command-start', { command: e.command, args: e.args, origin: e.origin })
    const answer = await next(e)
    feed.report('command-end', { command: e.command, text: answer?.text })
    return answer
  })

  on('session.end', async ($, e, next) => {
    feed.report('session-end', { reason: e.reason, session: e.sessionId })
    return next(e)
  })

  on('classic.*', ($, e, next) => {
    const { hook_event_name: name, ...told } = e
    if (name && !TOLD_ELSEWHERE.has(name)) feed.report('hook', { name, told })
    return next(e)
  })
}

function pieceOf(chunk) {
  if (chunk.kind === 'text' || chunk.kind === 'thinking') return { part: chunk.kind, block: chunk.index, text: chunk.text }
  if (chunk.kind === 'input') return { part: 'input', block: chunk.index, text: chunk.json }
  if (chunk.kind === 'tool') return { part: 'tool', block: chunk.index, call: chunk.id, tool: chunk.name, text: '' }
  return undefined
}
