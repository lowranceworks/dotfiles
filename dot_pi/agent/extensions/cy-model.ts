/**
 * Cy brief model header.
 *
 * Cy's `cy orchestrate` picks the model for each Pi brief at send time
 * (local Bonsai after hours, the cloud model otherwise) and prefixes the
 * brief with one line:
 *
 *   <!-- cy-model: <provider>/<model id> -->
 *
 * The pane usually started hours earlier, so the model can't be chosen at
 * launch. This handler switches to the named model, strips the line, and
 * passes the rest through as the prompt. An unknown model or missing auth
 * is reported and the brief still runs on the current model: a brief is
 * never dropped over a model switch. Input without the line is untouched.
 */

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const HEADER = /^<!-- cy-model: ([^/\s]+)\/(.+?) -->\r?\n/;

export default function (pi: ExtensionAPI) {
  pi.on("input", async (event, ctx) => {
    const m = HEADER.exec(event.text);
    if (!m) return { action: "continue" };
    const [line, provider, id] = m;
    const rest = event.text.slice(line.length);

    const alreadyOn = ctx.model?.provider === provider && ctx.model?.id === id;
    if (!alreadyOn) {
      const target = ctx.modelRegistry.find(provider, id);
      if (!target) {
        ctx.ui.notify(`cy-model: ${provider}/${id} not in model registry; keeping current model`, "error");
      } else if (!(await pi.setModel(target))) {
        ctx.ui.notify(`cy-model: no auth for ${provider}/${id}; keeping current model`, "error");
      }
    }
    return { action: "transform", text: rest };
  });
}
