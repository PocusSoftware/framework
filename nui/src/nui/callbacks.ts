import { emitNuiCallback } from '../debug/callbacks.ts';
import { isBrowser, resourceName } from './env.ts';
import type {
    NuiCallbackData,
    NuiCallbackReturn,
    NuiCallbackType,
} from './types.ts';

export async function sendNuiCallback<T extends NuiCallbackType>(
    type: T,
    data: NuiCallbackData[T],
): Promise<NuiCallbackReturn[T]> {
    if (isBrowser) {
        return emitNuiCallback(type, data);
    }

    const response = await fetch(`https://${resourceName}/${type}`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify(data),
    });

    return await response.json();
}
