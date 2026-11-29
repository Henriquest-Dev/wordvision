# Saldo+

App Android **nativo** de gestão financeira pessoal para um único utilizador.
Funciona **100% offline**: não há servidor, nem login, nem hospedagem. Os dados ficam só no telemóvel (SQLite).

- Moeda: Metical, mostrado como `1.250 MT` (ponto nos milhares, sem casas decimais por defeito).
- Idioma: português de Moçambique.
- Android mínimo: 8.0 (API 26).
- Visual: roxo, cartões arredondados, barra inferior com botão **+** central encaixado.

## Funcionalidades

| Ecrã | O que faz |
|---|---|
| **Hoje** | "Podes gastar hoje" (verde/amarelo/vermelho), saldo do mês, grelha de registo rápido (1 toque, vibração e *DESFAZER* de 5 s; pressão longa para mudar o valor), "Hoje não comi fora / não tive aulas / não gastei", internet hoje, pontuação da semana, últimos gastos (deslizar apaga, tocar edita) |
| **+ (centro)** | Gasto manual, pacote de internet, salário, dinheiro extra, depósito numa meta |
| **Orçamento** | Categorias com barras de limite e detalhe com gráfico · Metas (depositar/retirar, "guarda X por semana", celebração e "registar compra") · Reserva (retirada com confirmação dupla e motivo) |
| **Resumo** | Recebido/gasto/poupado/sobra, gráfico circular por categoria, saldo ao longo do mês, top 3, dia da semana em que mais gastas, 6 meses por categoria, **Fechar mês** |
| **Mais** | Histórico com filtros e pesquisa, internet, conquistas, fixas, entradas, botões, definições |
| **Internet** | Pacotes hoje/semana/mês, trabalho vs lazer, gráfico de 30 dias, limites (folha com controlo deslizante), "em perspetiva", poupado com o Modo Pausa, comparação com o mês anterior, sequência e recorde, custo por GB |
| **Modo Pausa** | No 2.º pacote do dia: motivo obrigatório, custo traduzido, contagem de 10 s antes de "Comprar mesmo assim" |
| **Salário** | Regista → separa as fixas → passo **obrigatório** "Separar para mim" (ou "Hoje não consigo") → plano do mês |
| **Widgets** | Pequeno (podes gastar + saldo) e médio (+ 4 botões que registam sem abrir o app; internet abre o app) |
| **Segurança** | PIN de 4 dígitos (guardado como hash) e impressão digital; "esconder valores" |
| **Backup** | Exportar/importar `.json` (guardar ou partilhar por WhatsApp/Drive), exportar mês em `.csv`, apagar tudo com confirmação dupla |
| **Notificações** | Noite (hora configurável), manhã nos dias de aulas, alertas de limite (80% e 100% da internet), fixas, dia do salário, salário em atraso, pontuação de domingo, backup mensal; cada tipo liga/desliga |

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
