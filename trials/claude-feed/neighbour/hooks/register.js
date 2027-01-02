export function register(on) {
  on('session.start', async ($, e, next) => {
    await $.command.register({ name: 'greet', description: 'Says hello.' })
    return next(e)
  })
  on('command.run', { command: 'greet' }, () => ({ text: 'Hello from the neighbour' }))
  on('http.fetch', ($, e, next) => next(e))
  on('turn.step', async function* ($, e, next) {
    return yield* next(e)
  })
}
