import type {
    NuiCallbackData,
    NuiCallbackReturn,
    NuiCallbackType,
} from '../nui/types.ts';

type Handler<T extends NuiCallbackType> = (
    data: NuiCallbackData[T],
) => NuiCallbackReturn[T];

type Handlers = {
    [K in NuiCallbackType]: Handler<K>;
};

const handlers: Partial<Handlers> = {};

export function debugNuiCallback<T extends NuiCallbackType>(
    type: T,
    handler: Handlers[T],
) {
    handlers[type] = handler;

    return () => {
        delete handlers[type];
    };
}

export function emitNuiCallback<T extends NuiCallbackType>(
    type: T,
    data: NuiCallbackData[T],
): NuiCallbackReturn[T] {
    const handler = handlers[type];

    if (typeof handler === 'undefined') {
        throw new Error(`Debug handler not defined for callback '${type}'`);
    }

    return handler(data);
}
