export enum NuiCallbackType {
    UiLoaded = 'loaded',
}

export interface NuiCallbackData {
    [NuiCallbackType.UiLoaded]: null;
}

export interface NuiCallbackReturn {
    [NuiCallbackType.UiLoaded]: true;
}

export enum NuiMessageType {
    ClientLoaded = 'loaded',
    KillFeedEntry = 'killFeedEntry',
}

interface KillFeedPlayer {
    name: string;
}

export interface NuiMessageData {
    [NuiMessageType.ClientLoaded]: null;
    [NuiMessageType.KillFeedEntry]: {
        hasSelf: boolean;
        victim: KillFeedPlayer;
        killer: KillFeedPlayer;
    };
}

export interface NuiMessage<T extends NuiMessageType> {
    type: T;
    data: NuiMessageData[T];
}
