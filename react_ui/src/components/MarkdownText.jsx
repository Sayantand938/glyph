import ReactMarkdown from 'react-markdown'
import remarkMath from 'remark-math'
import rehypeKatex from 'rehype-katex'
import 'katex/dist/katex.min.css'

/// MarkdownText — renders markdown + LaTeX math.
/// Supports $...$ (inline math) and $$...$$ (block math).
/// Use this instead of plain <p> or <span> for any user-content text.
export function MarkdownText({ children, className = '' }) {
  return (
    <div className={`markdown-body ${className}`}>
      <ReactMarkdown
        remarkPlugins={[remarkMath]}
        rehypePlugins={[rehypeKatex]}
        components={{
          // Style overrides to match our OLED black theme
          p: ({ children }) => <p className="m-0 leading-relaxed">{children}</p>,
          strong: ({ children }) => (
            <strong className="font-bold text-white">{children}</strong>
          ),
          em: ({ children }) => <em className="italic text-zinc-300">{children}</em>,
          code: ({ children, className }) => {
            const isBlock = className?.includes('language-')
            if (isBlock) {
              return (
                <pre className="bg-zinc-900 border border-zinc-800 rounded-lg p-3 my-2 overflow-x-auto">
                  <code className="text-sm text-zinc-300 font-mono">{children}</code>
                </pre>
              )
            }
            return (
              <code className="bg-zinc-800 px-1.5 py-0.5 rounded text-sm text-blue-400 font-mono">
                {children}
              </code>
            )
          },
          ul: ({ children }) => (
            <ul className="list-disc list-inside my-2 space-y-1 text-zinc-300">{children}</ul>
          ),
          ol: ({ children }) => (
            <ol className="list-decimal list-inside my-2 space-y-1 text-zinc-300">{children}</ol>
          ),
          li: ({ children }) => <li className="text-zinc-300">{children}</li>,
          h1: ({ children }) => (
            <h1 className="text-xl font-bold text-white mt-4 mb-2">{children}</h1>
          ),
          h2: ({ children }) => (
            <h2 className="text-lg font-bold text-white mt-3 mb-2">{children}</h2>
          ),
          h3: ({ children }) => (
            <h3 className="text-base font-bold text-white mt-2 mb-1">{children}</h3>
          ),
          blockquote: ({ children }) => (
            <blockquote className="border-l-2 border-zinc-700 pl-4 my-2 text-zinc-400 italic">
              {children}
            </blockquote>
          ),
          a: ({ children, href }) => (
            <a
              href={href}
              className="text-blue-400 hover:text-blue-300 underline"
              target="_blank"
              rel="noopener noreferrer"
            >
              {children}
            </a>
          ),
          hr: () => <hr className="border-zinc-800 my-4" />,
        }}
      >
        {children}
      </ReactMarkdown>
    </div>
  )
}
