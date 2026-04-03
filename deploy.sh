#!/bin/bash
# VoiceRead - Deploy Script (Bash/Linux/Mac)
# Execute: ./deploy.sh

set -e

echo "VoiceRead - Deploy Script"
echo "=========================="
echo ""

SITE_NAME="${1:-}"
DEPLOY_DIR="${2:-build/web}"

if [ -z "$SITE_NAME" ]; then
    read -p "Digite o nome do site Netlify: " SITE_NAME
fi

if [ ! -d "$DEPLOY_DIR" ]; then
    echo "Erro: Pasta '$DEPLOY_DIR' não encontrada. Execute 'flutter build web' primeiro."
    exit 1
fi

echo "📦 Criando arquivo zip..."
ZIP_NAME="voiceread-deploy-$(date +%Y%m%d-%H%M%S).zip"
zip -r "$ZIP_NAME" "$DEPLOY_DIR"

echo "🚀 Fazendo deploy para Netlify..."
if [ -z "$NETLIFY_AUTH_TOKEN" ]; then
    echo "Erro: Variável NETLIFY_AUTH_TOKEN não definida."
    echo "Defina com: export NETLIFY_AUTH_TOKEN='seu-token'"
    exit 1
fi

RESPONSE=$(curl -s -X POST "https://api.netlify.com/api/v1/sites" \
    -H "Authorization: Bearer $NETLIFY_AUTH_TOKEN" \
    -F "site=@$ZIP_NAME" \
    -F "site_name=$SITE_NAME")

if echo "$RESPONSE" | grep -q "url"; then
    echo ""
    echo "✅ Deploy concluído!"
    echo "URL: $(echo $RESPONSE | grep -o '"url":"[^"]*"' | cut -d'"' -f4)"
else
    echo ""
    echo "❌ Erro no deploy"
    echo "$RESPONSE"
fi

rm -f "$ZIP_NAME"