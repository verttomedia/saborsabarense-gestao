# Hub Sabor Sabarense

Sistema interno do Sabor Sabarense, acelerado pela Vertto Media. Tudo gratuito:

- **Site**: GitHub Pages (hospedagem grátis).
- **Banco de dados e logins**: Supabase, plano Free (cada pessoa tem e-mail e senha próprios).
- **Alimentação automática**: todo dia às 17h12, o robô lê os relatórios que a gerente sobe na pasta do Drive e grava no banco. O site mostra os dados na hora.

## Configuração (feita uma única vez)

### 1. Criar o banco (Supabase)
1. Entre em supabase.com e clique em **Start your project**. Dá para entrar com a conta do GitHub.
2. Clique em **New project**:
   - nome: `saborsabarense-gestao`;
   - região: **South America (São Paulo)**;
   - crie uma senha do banco e guarde-a com você. Ela não é usada no site.
3. No menu **SQL Editor**, cole todo o conteúdo do arquivo `supabase/schema.sql` e clique em **Run**.

### 2. Proteger os logins
Em **Authentication → Sign In / Providers**:
- desligue **Allow new users to sign up**, para que só entre quem for convidado;
- deixe **Email** ligado.

Em **Authentication → URL Configuration**:
- **Site URL**: o endereço do site, por exemplo `https://verttomedia.github.io/saborsabarense-gestao/`;
- **Redirect URLs**: o mesmo endereço.

### 3. Ligar o site ao banco
1. Abra **Project Settings → API** (ou **API Keys**).
2. Copie a **Project URL** e a **publishable key** (ou a "anon public").
3. Cole as duas no arquivo `config.js`.

A publishable/anon key pode ficar pública: sem login ela não lê nada.

**Nunca** coloque a *secret key* (ou *service_role*) no site. Ela vai somente para o robô, salva como segredo do ambiente do Claude.

### 4. Convidar as pessoas
Em **Authentication → Users → Invite user**, coloque o e-mail de cada pessoa: os sócios, a gerente e a equipe da Vertto.

Cada uma recebe um e-mail, clica no link e cria a própria senha. Se alguém esquecer a senha, use **Esqueci minha senha** na tela de entrada.

Para tirar o acesso de alguém, basta apagar o usuário nessa mesma tela.

## Uso no dia a dia
- O endereço do site pode virar atalho no celular: no navegador, use **Adicionar à tela inicial**.
- Todas as alterações aparecem na hora para quem estiver com o site aberto.
- Cada registro guarda quem alterou por último e quando.

## Limites do plano grátis
- **Supabase Free**: 500 MB de banco (anos de uso para este volume) e até 50 mil usuários.
- Projetos parados por 7 dias são pausados. Como o robô roda todo dia, isso não acontece.
- **GitHub Pages**: grátis para repositórios públicos. Mesmo com o repositório público, os dados ficam somente no Supabase, protegidos por login. O código do site não contém dados do restaurante.
