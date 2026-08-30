import type { NuiMessage, NuiMessageType } from '../nui/types.ts';

export function debugNuiMessage<T extends NuiMessageType>(
    message: NuiMessage<T>,
) {
    window.postMessage(message);
}
