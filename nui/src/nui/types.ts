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
    ProgressBar = 'progressBar',
}

interface KillFeedPlayer {
    name: string;
}

export type ProgressBarData =
    | { active: true; label: string; duration: number }
    | { active: false };

export interface NuiMessageData {
    [NuiMessageType.ClientLoaded]: null;
    [NuiMessageType.KillFeedEntry]: {
        hasSelf: boolean;
        victim: KillFeedPlayer;
        killer: KillFeedPlayer;
    };
    [NuiMessageType.ProgressBar]: ProgressBarData;
}

export interface NuiMessage<T extends NuiMessageType> {
    type: T;
    data: NuiMessageData[T];
}
