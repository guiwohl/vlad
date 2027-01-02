import { createFeed } from './feed.js'
import { observe } from './observe.js'
import { answerRequests } from './requests.js'
import { followOrders } from './orders.js'

export function register(on) {
  const feed = createFeed()
  const session = { turn: undefined }

  on('session.start', async ($, e, next) => {
    const socketPath = await $.env.get('VLAD_FEED_SOCKET')
    const terminal = await $.env.get('VLAD_TERMINAL')
    if (!socketPath || !terminal) {
      feed.silence()
      return next(e)
    }
    feed.open(terminal, {
      fetch: (url, init) => $.http.fetch(url, { ...init, socketPath }),
      pause: (milliseconds) => $.clock.sleep(milliseconds),
    })
    const [id, info, version, model, commands] = await Promise.all([
      $.session.id(), $.session.info(), $.session.version(), $.session.model(), $.command.list(),
    ])
    feed.report('hello', {
      session: id,
      transcript: info.transcriptPath,
      version: version.version,
      model,
      cwd: e.cwd,
      commands: commands.map(({ name, source }) => ({ name, source })),
    })
    followOrders(feed, {
      command: ({ command, args }) => $.command.run({ command, args: args ?? '' }),
      prompt: ({ text, wait }) => $.prompt.submit({ text, wait }),
      stop: () => $.turn.abort({ turnId: session.turn }),
      compact: ({ instructions }) => $.session.compact({ instructions }),
      draft: () => $.prompt.read(),
      fill: ({ text, mode }) => $.prompt.fill({ text, mode }),
      messages: ({ query }) => $.session.messages(query),
      load: ({ conversation }) => $.session.load(conversation),
      aside: ({ question }) => $.model.fork({ prompt: question }),
      agents: () => $.agent.list(),
      config: () => $.config.list(),
      configure: ({ key, value }) => $.config.set({ key, value }),
      session: () => $.session.id(),
      model: () => $.session.model(),
      info: () => $.session.info(),
      breakdown: () => $.session.usage({ breakdown: 'summary' }),
    })
    return next(e)
  })

  observe(on, feed, session)
  answerRequests(on, feed)
}
