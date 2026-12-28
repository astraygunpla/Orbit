# Orbit

Launcher em português e inglês para macOS 14 ou posterior. A versão compilada usa Apple Silicon e assinatura local. Para instalar, arraste Orbit.app para Aplicativos. Também é possível abri-lo diretamente.

![Orbit com o tema Atomic Purple](docs/orbit.png)

## Primeira abertura

1. Autorize o acesso à pasta dos jogos se o macOS solicitar. O Orbit sugere as pastas que encontrar nas configurações locais do Astris, Dolphin e Ryujinx na primeira execução.
2. Use **⌘ O** para adicionar ou remover pastas. As subpastas entram na busca. Use **Automática** para misturar plataformas. Escolha uma plataforma específica para uma pasta exclusiva, especialmente quando houver imagens ISO ou CHD ambíguas.
3. Abra **Plataformas** com **⌘ E**. Expanda o painel do console e escolha o emulador em **Selecionar**. Use **Outro aplicativo** para localizar um .app manualmente. O ícone, o caminho e os formatos aparecem dentro do painel.
4. Clique em **Ver jogos** e depois em **Jogar**. O Orbit envia o arquivo ao aplicativo escolhido. O emulador precisa estar configurado para rodar o jogo. Alguns emuladores também exibem sua janela ao iniciar.
5. Use **⌘ R** para atualizar a biblioteca depois de adicionar arquivos ou instalar emuladores.

## Candyglass

O Orbit 1.11 segue o [guia Candyglass 0.3](https://github.com/charlie5188/candyglass/blob/main/kit/CANDYGLASS.md). As 15 paletas usam os valores escuros de [themes.css](https://github.com/charlie5188/candyglass/blob/main/kit/themes.css), incluindo as exceções de painel claro do kit. Bondi é o tema padrão. Cada tema define a espessura e a cor da moldura, o relevo, a visibilidade da placa interna e os recortes ao lado do logo. A versão nativa usa SwiftUI, Canvas e AppKit para aproximar a iluminação e o acabamento. Não executa os scripts de refração do Chromium. O app funciona offline e inclui a [licença MIT do Candyglass](Art/Candyglass-LICENSE.txt).

Em **Configurações → Temas** ou **⌘ T**, escolha uma amostra para pré-visualizar a paleta. Confirme com **Concluído**, Return ou **A**. **Cancelar**, Esc ou **B** descarta a prévia.

A interface usa [Space Grotesk](https://github.com/google/fonts/tree/main/ofl/spacegrotesk) ([licença OFL](Art/SpaceGrotesk-OFL.txt)) para o texto e [DM Mono](https://github.com/google/fonts/tree/main/ofl/dmmono) ([licença OFL](Art/DMMono-OFL.txt)) nas abas, nos atalhos e nos dados dos jogos. Os 40 ícones [Orbit Mono](Art/OrbitIcons) são vetores locais que herdam a cor do controle. Os atalhos do gamepad mantêm os símbolos do macOS correspondentes ao controle conectado. Os separadores em relevo, campos de texto, seletores, interruptores, controles segmentados e deslizantes seguem o [kit Candyglass](https://charlie5188.github.io/candyglass/).

O Orbit adapta os componentes do kit e da [demonstração Candyglass](https://charlie5188.github.io/candyglass/) em SwiftUI e AppKit. As listas verticais exibem o trilho de 4 pontos e o puxador proporcional quando há conteúdo fora da área visível. Arraste o puxador para mudar de posição ou clique no trilho para avançar uma página. A rolagem do trackpad e do mouse continua disponível. Os menus de seleção e de contexto aceitam setas, Return e Esc. A barra de menus do macOS, as janelas nativas de seleção de arquivos e os pedidos de permissão mantêm a aparência do sistema.

## Configurações do Orbit

A engrenagem ou **⌘ ,** abre uma janela independente. Na aba **Geral**, selecione **Português** ou **English**. O idioma muda na hora. Os diálogos nativos do sistema seguem o idioma do macOS.

Na aba **Navegação**, use **Controle** para definir o botão de cada ação, ligar o analógico esquerdo e ajustar a zona morta e a repetição. Para alterar uma tecla, selecione **Teclado**, clique no atalho e pressione a nova tecla sem modificadores. Clique novamente para cancelar. Atribuir uma entrada já usada troca os dois atalhos. **Restaurar padrões** redefine os dois dispositivos. Essas opções valem apenas no Orbit.

Em **Arquivos**, adicione e remova pastas da biblioteca ou defina a plataforma de cada pasta. Em **Plataformas**, escolha o emulador de cada console. O interruptor **Plataforma ativa** mostra ou oculta o console na tela inicial, na biblioteca, nos filtros e nos favoritos. Desativá-lo preserva os ajustes.

**Excluir plataforma** pede confirmação e apaga definitivamente o cadastro, os formatos personalizados, a seleção do emulador, os argumentos e a configuração da capa. As pastas associadas voltam à detecção automática. Os arquivos de jogos, as capas individuais e os favoritos permanecem intactos. Para reutilizar o nome, crie uma nova plataforma. O Orbit 1.9 também descarta os cadastros marcados como removidos nas versões anteriores.

Para um console fora da lista, clique em **Nova plataforma** ou pressione **⌘ N**. Informe um nome único e as extensões dos jogos, como `gdi, cdi, chd`. O ponto inicial é opcional. A extensão `.app` é reservada ao Mac. Escolha o emulador da lista ou use **Outro aplicativo**. Você pode deixar essa escolha para depois.

Se uma extensão servir para vários consoles, como CHD, selecione uma pasta exclusiva ao criar a plataforma. Vincular uma pasta já cadastrada substitui a associação anterior dessa pasta. Use **Arquivos** para gerenciar outras pastas ou voltar à detecção automática. Clique em **Criar plataforma** para ativá-la e atualizar a biblioteca. Para renomeá-la ou alterar formatos, expanda a plataforma e clique em **Editar**.

Na tela inicial, o botão **…** abre o diálogo individual para personalizar argumentos de inicialização e capa. **Concluído** salva as duas alterações. **Cancelar** descarta as mudanças. Para jogos nativos do Mac, só a capa é configurável.

## Jogos da plataforma

**Ver jogos** mantém a aba **Plataformas** ativa e limita a busca e os favoritos ao console escolhido. O botão **A** joga e **B** volta. Use **X** para focar a busca e **LB/RB** para alternar entre **Nome A–Z**, **Recentes** e **Favoritos**. Recentes prioriza os jogos iniciados pelo Orbit.

**Y** abre o menu sobre o cartão do jogo selecionado. Use o direcional, **A** para confirmar e **B** ou **Y** para fechar. Com o mouse, clique com o botão direito no jogo.

- **Arquivar** oculta o jogo das listas sem alterar o arquivo. Use **Desfazer** no aviso ou **⌘ Z** enquanto ele estiver visível. Para restaurar mais tarde, abra **Arquivados** na lista da plataforma, selecione o jogo e escolha **Desarquivar**. Quando todos os jogos estão arquivados, **Ver jogos** abre o arquivo diretamente.
- **Excluir** solicita confirmação para mover o arquivo indicado ao Lixo do macOS. Para jogos Mac, isso inclui o pacote .app. Arquivos auxiliares separados não são movidos.

Em **Configurações → Geral**, desative **Sons da interface** para silenciar os efeitos de navegação, confirmação e retorno.

## Controles

Conecte o controle por Bluetooth ou USB ao macOS. O Orbit usa o framework Game Controller da Apple e mostra as ações no rodapé. Os símbolos variam por modelo e pelo mapeamento do sistema.

| Ação | Gamepad padrão | Teclado |
| --- | --- | --- |
| Navegar na grade de jogos | Direcional ou analógico esquerdo | Setas |
| Ver jogos ou jogar | A | Return |
| Voltar | B | Esc |
| Alternar entre Plataformas, Biblioteca e Favoritos | LT e RT | Q e E |
| Mudar plataforma ou filtro da Biblioteca e dos Favoritos | LB e RB | [ e ] |
| Buscar em toda a biblioteca na tela de plataformas | X | F ou ⌘ F |
| Abrir o menu superior na tela de plataformas | Y | S |
| Marcar ou desmarcar um favorito na biblioteca | X | F |
| Buscar na lista da plataforma | X | F ou ⌘ F |
| Alternar ordenação e favoritos na lista da plataforma | LB ou RB | [ ou ] |
| Abrir opções na lista da plataforma | Y | S |
| Buscar | | ⌘ F |
| Temas Candyglass | | ⌘ T |
| Configurações gerais | | ⌘ , |
| Plataformas e emuladores | | ⌘ E |
| Arquivos e pastas | | ⌘ O |
| Nova plataforma | | ⌘ N |

Na tela de plataformas, **Y** destaca o botão de busca no canto superior direito. Use o direcional, o analógico esquerdo, LB/RB ou as setas para escolher **Buscar**, **Atualizar** ou **Configurações**. Confirme com **A** ou saia com **B** ou **Y**.

Na faixa de plataformas, use LB/RB, o analógico esquerdo ou as setas do teclado. O direcional digital fica inativo nessa faixa. Os indicadores LB/RB e LT/RT também aceitam cliques e acompanham o mapeamento atual. A troca entre Biblioteca e Favoritos preserva o filtro de plataforma. Em Configurações, LT/RT alternam as abas e LB/RB percorrem os consoles da aba Plataformas. Use mouse e teclado para configurar os emuladores e escolher pastas. O Orbit deixa de ler comandos ao perder o foco. Configure o controle dentro de cada emulador para jogar. O perfil reduzido de dois botões usa A para confirmar e X para voltar.

## Biblioteca e integração

- O Dolphin recebe os argumentos `-b`, `-e` e o caminho do jogo. O Astris recebe o arquivo pelo mecanismo de abertura de documentos do macOS. Jogos nativos em pacotes .app são abertos pelo macOS.
- A seleção automática procura apps conhecidos em Aplicativos. Para um emulador com parâmetros próprios, marque **Personalizar argumentos de inicialização**, use um argumento por linha e inclua `{jogo}` ou `{game}` onde deve entrar o caminho. Não use aspas. Não há execução via shell. Se o emulador exigir um núcleo ou BIOS, configure-o antes.
- Arquivos de atualização identificados pelo índice do Astris ou por padrões comuns de nome são ignorados. A filtragem por nome pode falhar. A identificação de formatos compartilhados também pode exigir uma pasta dedicada por plataforma.
- O Orbit usa capas locais do Astris, ícones de apps e imagens junto aos jogos com o mesmo nome-base em JPG, JPEG, PNG ou WebP. Quando não há capa, usa a imagem da plataforma. Clique com o botão direito em um jogo para trocar a capa. Se substituir o arquivo de imagem mantendo o nome, selecione-o novamente ou atualize a biblioteca com **⌘ R**.
- Os ajustes ficam em `~/Library/Application Support/OrbitLauncher/library.json`. Remover uma pasta da lista preserva os jogos. Nenhum jogo, emulador ou firmware está incluído.
- As plataformas adicionais compartilham as quatro ilustrações originais. O botão **Trocar capa** permite personalizá-las.

## Compilar e testar

Com o Xcode instalado, execute no Terminal dentro desta pasta.

```sh
./test.sh
./build.sh
```

O script produz `build/Orbit.app` para a arquitetura local. Para usar outro diretório, passe o caminho como primeiro argumento de `./build.sh`. Os testes usam jogos fictícios e um controle virtual da Apple. Para conferir os arquivos encontrados na máquina, compile Sources/Library.swift com Tests/Check.swift e execute o binário com `--local`. Esse modo lista os planos de abertura sem iniciar os jogos.


## Prévia da interface

O modo de prévia usa dados de exemplo e não grava preferências. Ele abre as janelas do app, exercita os controles e salva capturas para comparação visual.

```sh
./build.sh build/preview preview
build/preview/Orbit.app/Contents/MacOS/Orbit "$PWD/build/preview"
```
