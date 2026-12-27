import react from '@vitejs/plugin-react'
import tailwindcss from '@tailwindcss/vite'
import { defineConfig } from 'vite'

// https://vite.dev/config/
export default defineConfig({
  plugins: [react(), tailwindcss()],
  build: {
    rolldownOptions: {
      output: {
        // Split the monolithic bundle so no chunk exceeds Vite's 500 kB
        // warning threshold. Heaviest vendors get their own chunks;
        // everything else in node_modules shares a vendor chunk.
        codeSplitting: {
          groups: [
            {
              name(moduleId) {
                if (!moduleId.includes('node_modules')) return null
                if (/[\\/](katex|react-katex)[\\/]/.test(moduleId)) return 'katex'
                if (/[\\/](react|react-dom|scheduler)[\\/]/.test(moduleId)) {
                  return 'react-vendor'
                }
                if (
                  /[\\/](react-markdown|remark-[^\\/]+|rehype-[^\\/]+|unified|micromark[^\\/]*|mdast-util-[^\\/]+|hast-util-[^\\/]+|unist-util-[^\\/]+|vfile[^\\/]*|bail|trough|property-information|space-separated-tokens|comma-separated-tokens|decode-named-character-reference|character-entities[^\\/]*|web-namespaces|zwitch|longest-streak|markdown-table|ccount|estree-util-[^\\/]+|devlop)[\\/]/.test(
                    moduleId,
                  )
                ) {
                  return 'markdown'
                }
                return 'vendor'
              },
            },
          ],
        },
      },
    },
  },
})
