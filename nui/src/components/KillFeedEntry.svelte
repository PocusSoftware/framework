<script lang="ts">
import { fade } from 'svelte/transition';
import type { NuiMessageData, NuiMessageType } from '../nui/types.ts';

let { hasSelf, victim, killer }: NuiMessageData[NuiMessageType.KillFeedEntry] =
    $props();
</script>

<p out:fade={{ duration: 3000 }} class:self={hasSelf}>
    <span>{victim.name}</span>
    has killed
    <span>{killer.name}</span>
</p>

<style>
p {
    width: fit-content;
    padding: 0.65rem;
    background-color: rgba(0, 0, 0, 0.8);
    color: white;
    border-radius: 0.25rem;
}

p.self {
    background-color: rgba(0, 0, 0, 0.9);
    padding: 0.55rem;
    outline: 0.15rem solid red;
}

span {
    font-weight: bold;
}
</style>
