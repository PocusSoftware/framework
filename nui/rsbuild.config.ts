import { defineConfig } from '@rsbuild/core';
import { pluginSvelte } from '@rsbuild/plugin-svelte';

export default defineConfig({
    html: {
        template: './index.html',
    },
    output: {
        assetPrefix: './',
    },
    plugins: [pluginSvelte()],
});
