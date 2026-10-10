import { onDestroy, onMount } from 'svelte';
import type { NuiMessage, NuiMessageData, NuiMessageType } from './types.ts';

function isNuiMessage<T extends NuiMessageType>(
    message: unknown,
    type: T,
): message is NuiMessage<T> {
    return (
        typeof message === 'object'
        && message !== null
        && 'type' in message
        && message.type === type
    );
}

export function onNuiMessage<T extends NuiMessageType>(
    type: T,
    handler: (data: NuiMessageData[T]) => void,
) {
    function listener({ data }: MessageEvent<unknown>) {
        if (isNuiMessage(data, type)) {
            handler(data.data);
        }
    }

    onMount(() => window.addEventListener('message', listener));
    onDestroy(() => window.removeEventListener('message', listener));
}
