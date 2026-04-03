# VoiceRead - Deploy Package

Guia completo para deploy do VoiceRead (Flutter Web) no Netlify.

## Estrutura

```
VoiceRead-deploy/
├── README.md                 # Este arquivo
├── config/                  # Configurações de deploy
│   ├── config-netlify.toml  # Configuração principal do Netlify
│   ├── config_headers.yaml  # Headers (alternativo)
│   └── config_redirects.txt # Redirects (alternativo)
└── env/                     # Variáveis de ambiente
    ├── env.env.example.ini  # Template de variáveis
    └── env.env-setup-guide.md # Guia de configuração
```

## Deploy Rápido (Drag & Drop)

1. Faça build do Flutter: `flutter build web`
2. Compacte a pasta `build/web/` como `.zip`
3. No Netlify, arraste o arquivo.zip para "Drag & drop your site output folder here"
4. Configure as variáveis de ambiente no painel do Netlify

## Variáveis de Ambiente

Consulte `env/env.env-setup-guide.md` para instruções detalhadas.

### Variáveis Obrigatórias
- `FIREBASE_API_KEY` - Chave da API do Firebase
- `FIREBASE_PROJECT_ID` - ID do projeto Firebase

### Recursos
| Variável | Padrão | Descrição |
|----------|--------|-----------|
| `ENABLE_ANALYTICS` | true | Firebase Analytics |
| `ENABLE_CRASHLYTICS` | true | Relatórios de erro |
| `ENABLE_OCR` | true | Reconhecimento de texto em PDFs |
| `ENABLE_DEBUG_TOOLS` | false | Logs detalhados no console |

## Configurações Incluídas

- **Redirects**: SPA fallback para Flutter Router
- **Headers**: Segurança (X-Frame-Options, CSP) e cache
- **HTTPS**: Redirecionamento automático HTTP→HTTPS

## Suporte

Para problemas, verifique a documentação do Netlify ou Flutter Web.