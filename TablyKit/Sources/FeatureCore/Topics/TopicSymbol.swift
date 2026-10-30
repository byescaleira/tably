import Foundation

public enum TopicSymbol {
    public static func symbol(for key: String) -> String? {
        symbols[normalized(key)]
    }

    static func normalized(_ key: String) -> String {
        key.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .filter { $0.isLetter || $0.isNumber || $0 == "#" || $0 == "+" }
    }

    static let categories: [(symbol: String, keys: [String])] = [
        (
            "sparkles",
            [
                "ia", "ai", "inteligenciaartificial", "artificialintelligence", "llm", "llms",
                "gpt", "chatgpt", "openai", "claude", "claudecode", "anthropic", "gemini",
                "copilot", "githubcopilot", "deepseek", "llama", "ollama", "mistral", "agente",
                "agentes", "agent", "agents", "mcp", "prompt", "prompts", "rag", "genai",
            ]
        ),
        ("brain", ["machinelearning", "ml", "deeplearning", "redesneurais", "neural"]),
        (
            "building.2",
            [
                "google", "microsoft", "amazon", "nvidia", "netflix", "tesla", "samsung",
                "nubank", "ifood", "startup", "startups", "empresa", "empresas", "bigtech",
                "bigtechs",
            ]
        ),
        ("apple.logo", ["apple", "wwdc"]),
        (
            "arrow.triangle.branch",
            ["git", "github", "gitlab", "bitbucket", "commit", "commits", "pullrequest"]
        ),
        ("swift", ["swift", "swiftui"]),
        (
            "chevron.left.forwardslash.chevron.right",
            [
                "python", "javascript", "typescript", "js", "ts", "java", "kotlin", "go",
                "golang", "rust", "php", "ruby", "elixir", "erlang", "dart", "lua", "zig",
                "haskell", "scala", "clojure", "c#", "csharp", "c++", "cpp", "dotnet",
                "programacao", "programming", "codigo", "code", "opensource", "softwarelivre",
            ]
        ),
        (
            "globe",
            [
                "web", "frontend", "html", "css", "react", "nextjs", "vue", "angular", "svelte",
                "tailwind", "node", "nodejs", "deno", "bun", "navegador", "browser",
            ]
        ),
        (
            "cylinder.split.1x2",
            [
                "bancodedados", "bancosdedados", "database", "databases", "sql", "nosql",
                "postgres", "postgresql", "mysql", "mongodb", "redis", "sqlite", "supabase",
                "firebase",
            ]
        ),
        (
            "lock.shield",
            [
                "seguranca", "security", "ciberseguranca", "cybersecurity", "hacker", "hackers",
                "vulnerabilidade", "vulnerabilidades", "ataque", "ataques", "senha", "senhas",
                "golpe", "golpes", "malware", "ransomware", "phishing", "privacidade", "privacy",
                "criptografia", "lgpd", "vazamento", "cve",
            ]
        ),
        (
            "cloud",
            ["cloud", "nuvem", "aws", "azure", "googlecloud", "gcp", "serverless", "vercel"]
        ),
        ("shippingbox", ["docker", "kubernetes", "k8s", "container", "containers"]),
        ("server.rack", ["backend", "servidor", "servidores", "server", "vps", "devops", "api"]),
        (
            "terminal",
            [
                "linux", "ubuntu", "debian", "terminal", "bash", "shell", "cli",
                "linhadecomando", "vim", "neovim",
            ]
        ),
        (
            "iphone",
            [
                "mobile", "android", "ios", "iphone", "ipad", "flutter", "reactnative",
                "aplicativo", "aplicativos",
            ]
        ),
    ]

    static let symbols: [String: String] = Dictionary(
        categories.flatMap { category in category.keys.map { ($0, category.symbol) } },
        uniquingKeysWith: { first, _ in first })
}
