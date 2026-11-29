# Saldo+

App Android **nativo** de gestão financeira pessoal para um único utilizador.
Funciona **100% offline**: não há servidor, nem login, nem hospedagem. Os dados ficam só no telemóvel (SQLite).

- Moeda: Metical, mostrado como `1.250 MT` (ponto nos milhares, sem casas decimais por defeito).
- Idioma: português de Moçambique.
- Android mínimo: 8.0 (API 26).
- Visual: roxo, cartões arredondados, barra inferior com botão **+** central encaixado.

## Funcionalidades

Navegação: **Início · Carteira · + · Relatórios · Perfil** (barra branca com o botão roxo "+" encaixado, como no modelo de referência).

| Ecrã | O que faz |
|---|---|
| **Questionário inicial** | 13 perguntas: dinheiro disponível agora, salário e dia, outras entradas, contas fixas (com prioridade), transporte, comida fora, internet, outros gastos por categoria, dívidas/pagamentos pendentes, reserva de emergência, metas e horas dos lembretes. No fim mostra o plano do mês. Pode ser refeito em Perfil. |
| **Início** | Saldo disponível (atualizável à mão no "+"), livre após pagamentos, "Podes gastar hoje", próximos pagamentos (o prioritário em roxo), registo rápido, internet, pontos e transações recentes |
| **Carteira** | Gráfico do mês por categoria, atalhos (atualizar saldo, pagamentos, metas, reserva, entradas) e categorias com limite |
| **Pagamentos** | Pagamentos previstos e despesas fixas, **Prioritário** ou **Pode esperar**, com data; "Pagar" cria o gasto |
| **Metas** | Plano de poupança: quanto guardar por mês para cada meta e para a reserva, e quanto sobra do salário |
| **Reserva** | Saldo e meta da reserva; **declarar emergência** (tipo, valor, descrição) — sai primeiro da reserva e fica no relatório |
| **Relatórios** | Por mês: recebido, gasto, guardado, sobra, onde gastaste, quando gastaste (dia a dia), emergências; exporta **PDF** e CSV |
| **Desfazer** | Todas as ações mostram "Desfazer" e ficam em **Perfil › Últimas ações** para desfazer mais tarde |
| **Lembretes** | Todas as noites: "Confirmaste os gastos de hoje?" (não aparece se já confirmaste); de manhã: quanto podes gastar e os pagamentos prioritários do dia |
| Também | Internet e Modo Pausa, botões rápidos, pontuação e conquistas, widget no ecrã inicial, PIN/impressão digital, backup |

### Proteção dos dados

Os dados são teus e ficam **só no telemóvel**. Não há servidor nem nuvem.

- **Gravação segura:** SQLite em modo WAL com `synchronous=FULL`. Cada ação de vários passos é gravada numa **transação atómica**, ou seja, fica gravada por inteiro ou não fica. Isso cobre o salário com fixas e reserva, o extra dividido, a compra de uma meta, a retirada da reserva e o fecho do mês.
- **Verificação a cada arranque** (`lib/services/integridade.dart`):
  - confirma o ficheiro com `PRAGMA integrity_check`;
  - confirma as 18 tabelas, as colunas e os índices contra o esquema declarado em `lib/database/db.dart`;
  - repõe definições, categorias base e conquistas em falta;
  - liga a "Outros" os registos sem categoria;
  - deixa um único mês aberto;
  - recalcula o saldo das metas a partir dos movimentos;
  - repõe como "por pagar" as despesas fixas pagas cujo gasto foi apagado;
  - remove valores inválidos.
- **Cópias automáticas:** um ficheiro `.json` por dia na pasta privada do app, mantendo as últimas 7. Antes de importar um backup ou de apagar tudo, é feita sempre uma cópia extra. A escrita usa um ficheiro temporário e só depois o renomeia, para nunca deixar uma cópia a meio.
- **Recuperação:** se a base de dados estiver danificada, o ficheiro é guardado à parte (`.danificado-<data>`) e os dados são recuperados da cópia mais recente.
- **Migrações versionadas:** o esquema tem versão (v3: ações para desfazer, emergências, prioridade dos pagamentos) e as atualizações do app migram os dados sem perdas. Os backups antigos continuam a importar.
- **Desfazer seguro:** cada ação fica registada na tabela `acao` e tudo o que grava leva o seu `acao_id`; desfazer remove essas linhas numa só transação e recalcula as metas.
- O ecrã **Mais › Dados** mostra o estado, a contagem por tabela e as cópias, com as opções "Verificar" e "Restaurar".

### Design

- Baseado no modelo roxo escolhido: fundo branco, cartões cinza claros e planos, cartão de saldo em lilás suave, roxo só como cor de destaque, valores negativos a vermelho.
- Tipografia **Inter** e ícones de linha **Phosphor** (fontes incluídas em `assets/fonts`, licenças OFL e MIT). Sem emojis.
- Animações discretas: entrada suave das secções, escala ao premir, números que contam, barras que enchem (`lib/widgets/animacoes.dart`); respeitam a opção do Android "Remover animações".
- Modo escuro automático.

### Regras de cálculo (secção 6 do enunciado)

- O mês financeiro vai do dia do salário até à véspera do salário seguinte (o dia 30 em fevereiro passa a 28/29).
- **Dinheiro livre** = saldo transitado + entradas − fixas (pagas e por pagar) − reserva e metas − gastos.
- **Previstos restantes** = (transporte + comida) × dias de aulas restantes, sem os dias marcados.
- **Podes gastar hoje** = (livre − previstos restantes) ÷ dias até ao salário (incluindo hoje) + previstos de hoje. Se der negativo, mostra 0 e o aviso.
- O limite do dia é calculado com o saldo do início do dia, por isso fica fixo durante o dia. O cartão mostra quanto **ainda** podes gastar.
- Todos os valores são inteiros (MT).

As regras estão em `lib/services/calculo.dart` e são testadas em `test/calculo_test.dart`.

## Estrutura

```
lib/
  main.dart                 arranque, tema, configuração inicial, bloqueio
  models/                   modelos e configurações
  database/                 SQLite: tabelas, dados iniciais e repositório
  services/                 cálculo, estado, notificações, widget, backup, dados de teste
  screens/                  todos os ecrãs
  widgets/                  componentes reutilizados e registo rápido
  theme/                    cores e tema (claro/escuro)
android/app/src/main/
  kotlin/.../SaldoWidgets.kt   widgets do ecrã inicial
  res/layout, res/xml          layouts e configuração dos widgets
test/
  calculo_test.dart         regras de cálculo e fluxo completo (salário → fechar mês, backup)
  integridade_test.dart     reparação de danos, transações atómicas, migração v1→v3, backups antigos
  carteira_test.dart        ajuste de saldo, pagamentos com prioridade, emergências e desfazer
  ecras_test.dart           desenha todos os ecrãs principais (falha com erros de layout)
```

## Requisitos

- [Flutter SDK](https://docs.flutter.dev/get-started/install) estável (testado com 3.50).
- Android SDK (via Android Studio ou *command-line tools*) com a plataforma 36.
- Java 17 ou mais recente.

Confirma com `flutter doctor`.

## Correr em modo debug

```bash
cd saldo_mais
flutter pub get
flutter run            # com um telemóvel ligado por USB (depuração USB ativa) ou um emulador
```

Em modo debug, **Definições › Backup e dados › Carregar dados de teste** preenche o app com um mês de exemplo.

## Gerar o APK

```bash
cd saldo_mais
flutter build apk --release
```

O ficheiro fica em:

```
build/app/outputs/flutter-apk/app-release.apk
```

Para um APK mais pequeno por tipo de processador: `flutter build apk --release --split-per-abi`. Gera `app-arm64-v8a-release.apk`, que serve para a maioria dos telemóveis recentes.

> O APK de release é assinado com a chave de *debug*, o que basta para instalar por sideload. Para publicar numa loja, cria uma chave própria: <https://docs.flutter.dev/deployment/android#sign-the-app>.

## Instalar no telemóvel

1. Copia o `app-release.apk` para o telemóvel (cabo USB, WhatsApp, Google Drive…).
2. Abre o ficheiro no telemóvel.
3. Se o Android pedir, ativa **"Instalar apps de fontes desconhecidas"** para a app que usaste para abrir o ficheiro (Definições › Apps › Acesso especial › Instalar apps desconhecidas).
4. Toca em **Instalar** e abre o **Saldo+**.

Para adicionar o widget: pressão longa no ecrã inicial › Widgets › Saldo+.

## Testes

```bash
flutter test
# capturas de ecrã dos ecrãs principais:
CAPTURAS=/tmp/capturas flutter test test/ecras_test.dart
```

## Limitações conhecidas

- A pontuação do dia e o aviso de domingo são recalculados sempre que o app é aberto. O app não corre em segundo plano à meia-noite, por isso a notificação de domingo usa a pontuação da última vez que o abriste.
- O aviso da manhã ("Hoje podes gastar X MT") para os dias seguintes é uma estimativa, que assume que gastas exatamente o limite de hoje. Atualiza-se cada vez que abres o app.
