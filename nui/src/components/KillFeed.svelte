<script lang="ts">
import { onNuiMessage } from '../nui/messages';
import { NuiMessageType, type NuiMessageData } from '../nui/types';
import KillFeedEntry from './KillFeedEntry.svelte';

let nextId = 1;
let entries: {
    id: number;
    entry: NuiMessageData[NuiMessageType.KillFeedEntry];
}[] = $state([]);

onNuiMessage(NuiMessageType.KillFeedEntry, (entry) => {
    entries.push({ id: nextId++, entry });
    setTimeout(() => {
        entries.shift();
    }, 3000);
});
</script>

<div>
    {#each entries as { id, entry } (id)}
        <KillFeedEntry {...entry} />
    {/each}
</div>

<style>
div {
    position: absolute;
    top: 0;
    right: 0;
    padding: 1rem;

    overflow: hidden;
    height: 50vh;

    display: flex;
    flex-direction: column-reverse;
    justify-content: start;
    align-items: end;
    gap: 0.5rem;
}
</style>
