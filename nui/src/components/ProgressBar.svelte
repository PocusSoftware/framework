<script lang="ts">
import { fade } from 'svelte/transition';
import { onNuiMessage } from '../nui/messages';
import { NuiMessageType } from '../nui/types';

let active = $state(false);
let label = $state('');
let duration = $state(0);
let barEl: HTMLDivElement | undefined = $state();

onNuiMessage(NuiMessageType.ProgressBar, (data) => {
    if (!data.active) {
        active = false;
        return;
    }

    label = data.label;
    duration = data.duration;
    active = true;

    requestAnimationFrame(() => {
        barEl?.getAnimations().forEach((anim) => anim.cancel());
        barEl?.animate([{ width: '0%' }, { width: '100%' }], {
            duration,
            easing: 'linear',
            fill: 'forwards',
        });
    });
});
</script>

{#if active}
    <div class="wrapper" out:fade={{ duration: 200 }}>
        <p>{label}</p>
        <div class="track">
            <div class="fill" bind:this={barEl}></div>
        </div>
    </div>
{/if}

<style>
.wrapper {
    position: absolute;
    bottom: 8vh;
    left: 50%;
    transform: translateX(-50%);

    width: 20rem;
    padding: 0.65rem;

    background-color: rgba(0, 0, 0, 0.8);
    border-radius: 0.25rem;
}

p {
    width: fit-content;
    margin-bottom: 0.4rem;
    color: white;
    font-weight: bold;
    font-size: 0.85rem;
    text-align: center;
}

.track {
    width: 100%;
    height: 0.4rem;
    overflow: hidden;

    background-color: rgba(255, 255, 255, 0.15);
    border-radius: 0.2rem;
}

.fill {
    width: 0%;
    height: 100%;
    background-color: white;
}
</style>
