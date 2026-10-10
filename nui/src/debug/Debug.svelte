<script lang="ts">
import { onMount } from 'svelte';
import { NuiCallbackType, NuiMessageType } from '../nui/types.ts';
import { debugNuiCallback } from './callbacks.ts';
import { debugNuiMessage } from './messages.ts';

onMount(() => {
    debugNuiCallback(NuiCallbackType.UiLoaded, (_) => {
        setTimeout(() => {
            debugNuiMessage({
                type: NuiMessageType.KillFeedEntry,
                data: {
                    hasSelf: false,
                    victim: {
                        name: 'one',
                    },
                    killer: {
                        name: 'two',
                    },
                },
            });
            setTimeout(() => {
                debugNuiMessage({
                    type: NuiMessageType.KillFeedEntry,
                    data: {
                        hasSelf: true,
                        victim: {
                            name: 'first',
                        },
                        killer: {
                            name: 'second',
                        },
                    },
                });
            }, 1000);
        }, 1000);

        debugNuiMessage({
            type: NuiMessageType.ProgressBar,
            data: { active: true, label: 'Using Medkit', duration: 4000 },
        });
        setTimeout(() => {
            debugNuiMessage({
                type: NuiMessageType.ProgressBar,
                data: { active: false },
            });
        }, 4000);

        return true;
    });
});
</script>
