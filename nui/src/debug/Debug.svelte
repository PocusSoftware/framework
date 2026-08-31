<script lang="ts">
import { NuiCallbackType, NuiMessageType } from '../nui/types.ts';
import { debugNuiCallback } from './callbacks.ts';
import { debugNuiMessage } from './messages.ts';

$effect(() => {
    return debugNuiCallback(NuiCallbackType.UiLoaded, (_) => {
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
        return true;
    });
});
</script>
