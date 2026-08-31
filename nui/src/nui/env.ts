interface NuiWindow extends Window {
    GetParentResourceName(): string;
}

function isNui(window: Window): window is NuiWindow {
    return 'invokeNative' in window;
}

export const isBrowser = !isNui(window);

export const resourceName = isNui(window)
    ? window.GetParentResourceName()
    : 'scf_mainmenu';
