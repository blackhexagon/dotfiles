Enable Figma MCP:
<https://github.com/anomalyco/opencode/issues/988#issuecomment-4022520800>

Dokploy MCP (`dokploy-u2b22`, `dokploy-sting`):
API keys come from Infisical (`infisical.trca.dev`, env `prod`, secrets
`U2B22_API_KEY` / `STING_API_KEY`) when the server starts. Needs a valid
`infisical login` session; if it has expired, the MCP server hangs on start.
Both are disabled by default; toggle them in the session when needed.

Claude code workaround
<https://github.com/griffinmartin/opencode-claude-auth/issues/73#issuecomment-4122618392>
