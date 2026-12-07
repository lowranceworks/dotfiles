/**
 * Vim `G` scrolls the transcript to the bottom.
 *
 * pi-vimmode binds `G` to "prompt end", and pi's `tui.altScreen.bottom` is a
 * global key: binding it to plain shift+g would stop G being typed anywhere.
 * This handler takes `G` only when the focused editor is pi-vimmode in NORMAL
 * mode with no pending count/operator/prefix, so `dG`, `5G`, `/G`, and
 * insert-mode `G` behave as before.
 *
 * pi-vimmode has no public mode API; `getVimMode()` and `modalState` are read
 * defensively, so if a pi-vimmode update renames them this does nothing.
 */

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { isKeyRelease, matchesKey } from "@earendil-works/pi-tui";

type VimEditor = {
  getVimMode?: () => string;
  modalState?: Record<string, unknown>;
};

type AltScreenTui = {
  getFocusedComponent?: () => unknown;
  scrollToBottom?: () => void;
};

const WIDGET = "vim-scroll-bottom";

function inIdleNormalMode(component: unknown): boolean {
  const editor = component as VimEditor | null;
  if (typeof editor?.getVimMode !== "function") return false;
  if (editor.getVimMode() !== "normal") return false;
  const s = editor.modalState ?? {};
  return !s.pending && !s.pendingEx && !s.pendingSearch && !s.pendingEasymotion;
}

export default function (pi: ExtensionAPI) {
  pi.on("session_start", async (_event, ctx) => {
    if (!ctx.hasUI) return;

    // The extension UI exposes no TUI handle; a zero-line widget below the
    // editor (no spacer is added there) captures it.
    let tui: AltScreenTui | undefined;
    ctx.ui.setWidget(
      WIDGET,
      (t) => {
        tui = t as AltScreenTui;
        return { render: () => [], invalidate() {} };
      },
      { placement: "belowEditor" },
    );

    ctx.ui.onTerminalInput((data) => {
      if (!matchesKey(data, "shift+g")) return undefined;
      if (typeof tui?.scrollToBottom !== "function") return undefined; // not alt-screen
      if (!inIdleNormalMode(tui.getFocusedComponent?.())) return undefined;
      if (!isKeyRelease(data)) tui.scrollToBottom();
      return { consume: true };
    });
  });
}
