const LONGEST_WAIT = 600_000
const PAUSE_WITHOUT_VLAD = 200

export function followOrders(feed, actions) {
  void follow()

  async function follow() {
    let after = 0
    while (feed.isOpen()) {
      const text = await feed.ask(`orders?after=${after}`, { timeoutMs: LONGEST_WAIT })
      if (text === undefined) {
        await feed.pause(PAUSE_WITHOUT_VLAD)
        continue
      }
      for (const order of JSON.parse(text)) {
        after = order.id
        void carryOut(order)
      }
    }
  }

  async function carryOut(order) {
    try {
      feed.report('done', { order: order.id, answer: await actions[order.do](order) })
    } catch (error) {
      feed.report('done', { order: order.id, refused: String(error?.message ?? error) })
    }
  }
}
