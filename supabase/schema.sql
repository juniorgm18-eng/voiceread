-- Criar tabela de livros
CREATE TABLE IF NOT EXISTS books (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id TEXT NOT NULL,
  name TEXT NOT NULL,
  text TEXT NOT NULL,
  pages TEXT[] NOT NULL,
  current_page INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Criar tabela de dados do usuário
CREATE TABLE IF NOT EXISTS user_data (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id TEXT UNIQUE NOT NULL,
  data JSONB,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Habilitar Row Level Security
ALTER TABLE books ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_data ENABLE ROW LEVEL SECURITY;

-- Criar políticas de acesso
CREATE POLICY "Users can access own books" ON books
  FOR ALL USING (auth.uid()::text = user_id);

CREATE POLICY "Users can access own data" ON user_data
  FOR ALL USING (auth.uid()::text = user_id);

-- Ou para acesso público (sem autenticação):
CREATE POLICY "Public access books" ON books
  FOR ALL USING (true);

CREATE POLICY "Public access data" ON user_data
  FOR ALL USING (true);

SELECT 'Tabelas criadas com sucesso!' as result;
