<script lang="ts">
import { onMount } from 'svelte';
import KillFeed from './components/KillFeed.svelte';
import ProgressBar from './components/ProgressBar.svelte';
import Debug from './debug/Debug.svelte';
import { sendNuiCallback } from './nui/callbacks.ts';
import { isBrowser } from './nui/env.ts';
import { onNuiMessage } from './nui/messages.ts';
import { NuiCallbackType, NuiMessageType } from './nui/types.ts';

onNuiMessage(NuiMessageType.ClientLoaded, async () => {
    await sendNuiCallback(NuiCallbackType.UiLoaded, null);
});

onMount(async () => {
    await sendNuiCallback(NuiCallbackType.UiLoaded, null);
});
</script>

<KillFeed />
<ProgressBar />

{#if isBrowser}
    <Debug />
{/if}
