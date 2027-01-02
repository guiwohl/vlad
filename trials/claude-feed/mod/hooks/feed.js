const LONGEST_BATCH = 512 * 1024
const MOST_WAITING = 8 * 1024 * 1024
const FIRST_DELAY = 50
const LONGEST_DELAY = 2000

export function createFeed() {
  const epoch = `${Date.now().toString(36)}-${Math.random().toString(36).slice(2, 10)}`
  let wire
  let owner
  let silent = false
  let wake = () => {}
  let sequence = 0
  let waiting = []
  let waitingSize = 0

  function report(kind, fields = {}) {
    if (silent) return
    const last = waiting[waiting.length - 1]
    if (kind === 'piece' && last && continues(last.event, fields)) {
      last.event.text += fields.text
      last.size += fields.text.length
      waitingSize += fields.text.length
    } else {
      sequence += 1
      keep({ sequence, at: Date.now(), kind, ...fields })
    }
    if (waitingSize > MOST_WAITING) forgetWaiting()
    wake()
  }

  function keep(event) {
    const size = JSON.stringify(event).length
    waiting.push({ event, size })
    waitingSize += size
  }

  function forgetWaiting() {
    const from = waiting[0].event.sequence
    const to = sequence
    sequence += 1
    waiting = []
    waitingSize = 0
    keep({ sequence, at: Date.now(), kind: 'lost', from, to })
  }

  async function pump() {
    while (!silent) {
      if (waiting.length === 0) await somethingToSay()
      const batch = takeBatch()
      let delay = FIRST_DELAY
      while (!silent && !(await send(batch))) {
        await wire.pause(delay)
        delay = Math.min(delay * 2, LONGEST_DELAY)
      }
    }
  }

  function somethingToSay() {
    return new Promise((resolve) => { wake = resolve })
  }

  function takeBatch() {
    const batch = []
    let size = 0
    while (waiting.length > 0 && (batch.length === 0 || size + waiting[0].size < LONGEST_BATCH)) {
      const first = waiting.shift()
      size += first.size
      batch.push(JSON.stringify(first.event))
    }
    waitingSize -= size
    return batch.join('\n')
  }

  async function send(body) {
    const answer = await ask('feed', { method: 'POST', body, timeoutMs: 10_000 })
    return answer !== undefined
  }

  async function ask(path, init) {
    const separator = path.includes('?') ? '&' : '?'
    try {
      const response = await wire.fetch(`http://vlad/${path}${separator}epoch=${epoch}&terminal=${owner}`, init)
      return response.ok ? response.text : undefined
    } catch {
      return undefined
    }
  }

  return {
    report,
    ask,
    open(terminal, given) {
      wire = given
      owner = encodeURIComponent(terminal)
      void pump()
    },
    silence() {
      silent = true
      waiting = []
    },
    isOpen: () => wire !== undefined && !silent,
    pause: (milliseconds) => wire.pause(milliseconds),
  }
}

function continues(last, piece) {
  return last.kind === 'piece' && last.part === piece.part && last.turn === piece.turn
    && last.step === piece.step && last.agent === piece.agent && last.block === piece.block
    && piece.part !== 'tool'
}
