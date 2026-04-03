# VoiceRead - Guia de Configuração

## Configuração do Supabase (Backend)

### 1. Criar Projeto no Supabase
1. Acesse [supabase.com](https://supabase.com)
2. Crie um novo projeto
3. Anote as credenciais:
   - **Project URL**: `https://xxxxx.supabase.co`
   - **Anon Key**:found in Settings → API

### 2. Criar Tabelas

```sql
-- Tabela de livros
create table books (
  id uuid default gen_random_uuid() primary key,
  user_id text not null,
  name text not null,
  text text not null,
  pages text[] not null,
  current_page integer default 0,
  created_at timestamp with time zone default now()
);

-- Tabela de progresso do usuário
create table user_data (
  id uuid default gen_random_uuid() primary key,
  user_id text unique not null,
  data jsonb,
  updated_at timestamp with time zone default now()
);

-- Habilitar RLS
alter table books enable row level security;
alter table user_data enable row level security;

-- Política de acesso
create policy "Users can access own books" on books
  for all using (auth.uid()::text = user_id);
```

### 3. Configurar no App

Edite `lib/services/supabase_service.dart` com suas credenciais:

```dart
void configureSupabase() {
  supabase.configure(
    url: 'https://SEU_PROJETO.supabase.co',
    anonKey: 'SUA_ANON_KEY'
  );
}
```

---

## Configuração da Vercel (Web)

### 1. Preparar Flutter Web

```bash
flutter config --enable-web
flutter build web
```

### 2. Deploy na Vercel

**Opção A - Via CLI:**
```bash
npm i -g vercel
vercel
```

**Opção B - Via GitHub:**
1. Faça push do código para GitHub
2. Acesse [vercel.com](https://vercel.com)
3. Importar projeto
4. Configurações:
   - Framework: Other
   - Build Command: `flutter build web`
   - Output Directory: `build/web`

### 3. Configurar vercel.json

O arquivo `vercel.json` já está configurado no projeto.

---

## Variáveis de Ambiente

Crie um arquivo `.env` (não committear):

```
SUPABASE_URL=https://xxxxx.supabase.co
SUPABASE_KEY=sua_chave_aqui
```

---

## Sincronização Automática

Para ativar sincronização com Supabase:

1. Configure as credenciais
2. Chame `supabase.syncUserData()`periodicamente
3. Use `supabase.getBooks()`ao iniciar o app

---

## Dúvidas?

- [Documentação Supabase](https://supabase.com/docs)
- [Documentação Vercel](https://vercel.com/docs)
