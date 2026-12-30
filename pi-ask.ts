// Pi never asks before it does something. This has it ask in Omamari, unless the user chose "never" in the settings.
const READS = ["read", "grep", "find", "ls"]

export default function (pi) {
  pi.on("session_start", (_event, ctx) => ctx.ui.setStatus("omamari", "asks"))
  pi.on("tool_call", async (event, ctx) => {
    if (READS.includes(event.toolName)) return
    const answer = await ctx.ui.input("omamari", JSON.stringify({ tool: event.toolName, input: event.input }), { signal: ctx.signal })
    if (answer !== "yes") return { block: true, reason: answer || "The user said no to this." }
  })
}
