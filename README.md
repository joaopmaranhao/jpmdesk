# jpmdesk

Scripts e tutorial para recriar um desktop GNOME escuro e minimalista no
Ubuntu: tema Orchis, ícones Tela, cursor Bibata, dock translúcida, terminal
Kitty desfocado com cantos arredondados, paleta Nord e atalhos de produtividade.

**Testado em:** Ubuntu 22.04.5 LTS, GNOME Shell 42.9, sessão X11.
Veja [Compatibilidade](#compatibilidade) para outras versões.

![Desktop: Kitty com divisões e abas sobre o wallpaper, barra superior e dock translúcidas](docs/screenshots/desktop.png)

## Capturas

**Terminal:** Kitty com fundo desfocado, cantos arredondados, divisões
(`Ctrl+\` e `Ctrl+=`), abas powerline e prompt Starship.

![Kitty com três painéis e duas abas](docs/screenshots/terminal.png)

**Grade de aplicativos** organizada em pastas por categoria
(`extras/organizar-apps.sh`):

![Pastas da grade de aplicativos](docs/screenshots/app-grid.png)

**VS Code** com One Dark Pro Monokai Darker, Material Icon Theme e barra de
título própria, combinando com o resto do sistema:

![VS Code](docs/screenshots/vscode.png)

> O wallpaper das capturas não faz parte do repositório.

## Visual

| Item | Valor |
|---|---|
| Tema GTK / Shell | Orchis-Dark |
| Ícones | Tela-blue-dark |
| Cursor | Bibata-Modern-Classic (preto), 24 px |
| Fontes | Inter 11 (interface), Inter Bold 11 (títulos), Ubuntu Mono 13 (mono) |
| Dock | Dash to Dock embaixo, ícones 44 px, preta a 55%, esconde sozinha, pontos nos apps abertos |
| Barra superior | Sem botão Atividades, 30 px (Just Perfection) |
| Janelas | Cantos arredondados de 12 px (também maximizadas), botões à direita |
| Desfoque | Barra superior, e fundo do Kitty e do GNOME Terminal (Blur my Shell) |
| Animação | Minimizar com "lâmpada mágica" |
| Terminal | Kitty, fundo `#0a0d12` a 90%, JetBrainsMono Nerd Font, zsh + Oh My Zsh + Starship |
| VS Code | One Dark Pro Monokai Darker, Material Icon Theme |
| Luz noturna | 19h às 7h, 3700 K |
| Área de trabalho | Sem ícones (DING desligado) |

## Instalação rápida

```bash
git clone <url-deste-repo> jpmdesk && cd jpmdesk
./install.sh --dry-run   # mostra tudo o que seria feito, sem mudar nada
./install.sh             # aplica (pede sudo só para instalar pacotes)
```

Depois, **reinicie o GNOME Shell** para carregar as extensões e a correção
dos cantos:

- **X11:** `Alt+F2`, digite `r` e Enter (as janelas continuam abertas).
- **Wayland:** saia e entre na sessão.

Antes de aplicar, o script salva um backup de todas as configurações. Para
voltar: `dconf load / < ~/.local/share/jpmdesk/backup/dconf-<data>.ini`.
Arquivos substituídos (`kitty.conf`, `.zshrc`, `settings.json` do VS Code)
também têm backup na mesma pasta.

### Modos e opções

| Comando | O que faz |
|---|---|
| `./install.sh` | Aplica tudo |
| `./install.sh --dry-run` | Só mostra os comandos e valores |
| `./install.sh --check` | Compara o sistema com o desejado e lista as diferenças (sai com código 2 se houver) |
| `./install.sh --only 40,50` | Roda só os módulos indicados |
| `./install.sh --skip 00` | Pula módulos (ex.: sem sudo) |

### Módulos

| Nº | Script | Conteúdo |
|---|---|---|
| 00 | `scripts/00-packages.sh` | Pacotes apt (único que usa sudo) |
| 10 | `scripts/10-themes.sh` | Orchis, Tela e Bibata |
| 20 | `scripts/20-fonts.sh` | Inter e Nerd Font JetBrainsMono |
| 30 | `scripts/30-extensions.sh` | Baixa do extensions.gnome.org a versão compatível com o seu GNOME e habilita |
| 35 | `scripts/35-rwc-blur-fix.sh` | Correção de compatibilidade entre cantos arredondados e desfoque ([detalhes](#cantos-arredondados--desfoque)) |
| 40 | `scripts/40-gnome-settings.sh` | Todas as configurações do GNOME (aparência, dock, barra, desfoque, cantos, luz noturna, atalhos) |
| 50 | `scripts/50-terminal.sh` | zsh, Oh My Zsh, Starship e `kitty.conf` |
| 60 | `scripts/60-vscode.sh` | Extensões de tema e chaves visuais do `settings.json` (mescla, não apaga o resto) |

## Personalizar

Todas as opções ficam em [`jpmdesk.conf`](jpmdesk.conf). Para mudar sem editar
o arquivo, crie um `local.conf` (ignorado pelo git) ou passe variáveis na linha
de comando:

```bash
ACCENT=green ./install.sh                       # destaque verde
THEME_MODE=light ./install.sh                   # tema claro
TERM_BG='#000000' TERM_OPACITY=0.85 ./install.sh --only 50
BUTTON_LAYOUT='close,minimize,maximize:' ./install.sh --only 40   # botões à esquerda
```

Opções principais: cor de destaque (`ACCENT`: blue purple pink red orange
yellow green grey), modo claro ou escuro, cursor, fontes, posição, tamanho e cor
da dock, raio dos cantos, apps desfocados (`BLUR_APPS`), fundo e opacidade do
terminal, tema do VS Code (`VSCODE_THEME`), horário e temperatura da luz noturna,
comandos dos atalhos e layout do teclado.

### Presets

Combinações prontas em [`presets/`](presets). Uma variável passada na linha de
comando ainda vence o preset.

| Preset | Ideia |
|---|---|
| `PRESET=macos` | Botões à esquerda, dock maior, cursor branco, cantos de 14 px |
| `PRESET=claro` | Tema e ícones claros, dock clara (terminal e VS Code continuam escuros) |
| `PRESET=produtividade` | Dock fixa à esquerda, botão Atividades, sem desfoque, maximizadas sem cantos (mais leve) |
| `PRESET=roxo` | Destaque roxo no tema, nos ícones, na dock e no terminal |

### Extras

- `extras/organizar-apps.sh`: organiza a grade de aplicativos em pastas (Dev,
  Mídia, Escritório, Internet, Jogos, Sistema). Edite as listas à vontade; apps
  não instalados são ignorados. `--reset-layout` reordena a grade em ordem
  alfabética. Aceita `--dry-run` e `--check`.
- `extras/login.sh`: tela de login (GDM) com o seu wallpaper de fundo (um por
  monitor, levemente escurecido), barra superior transparente, relógio com dia
  da semana e data (`qui 4 dez 15:21`), fonte Inter e lista de usuários
  legível sobre a imagem. Usa sudo e é reversível:
  ```bash
  extras/login.sh instalar            # aplica (veja em Trocar de usuário)
  extras/login.sh foto ~/eu.jpg       # sua foto de usuário (sem sudo)
  extras/login.sh remover             # volta ao padrão do Ubuntu
  ```
  O script copia o tema Yaru do sistema, acrescenta
  [`config/gdm/jpmdesk.css`](config/gdm/jpmdesk.css) e o registra como uma
  alternativa (`update-alternatives`); nenhum arquivo do Ubuntu é alterado.
  Se trocar o wallpaper, rode `extras/login.sh gerar && extras/login.sh instalar`
  de novo.
  A tela de login carrega o tema uma vez, ao iniciar; "Trocar de usuário"
  reaproveita a que já está aberta. Para ver a mudança sem reiniciar o PC:
  `sudo pkill -u gdm -x gnome-shell` (o GDM abre outra na hora; sua sessão
  não é afetada).
- `extras/brave.sh`: Brave com o visual do sistema: tema GTK (cores do
  Orchis), fontes Inter e JetBrainsMono nos sites, barra sem Rewards, Wallet,
  Leo e News, favoritos só na nova aba, abas verticais recolhidas (abrem ao
  passar o mouse), nova aba sem patrocínio e Economia de memória. Com o Brave
  **fechado**:
  ```bash
  extras/brave.sh --dry-run     # mostra cada mudança
  extras/brave.sh               # aplica (faz backup antes)
  extras/brave.sh --restaurar   # volta o último backup
  ```
  Pela interface (o script não alcança): wallpaper na nova aba (Personalizar >
  Imagem de fundo) e a extensão
  [Dark Reader](https://chromewebstore.google.com/detail/eimadpbcbfnmbkopoojfekhnkhdbieeh)
  para sites escuros.

## Atalhos

### GNOME

| Atalho | Ação |
|---|---|
| `Super+Enter` | Abre o terminal (Kitty) |
| `Super+E` | Abre o gerenciador de arquivos |
| `Super+B` | Abre o navegador (Brave se instalado, senão o padrão) |
| `Super+S` | Visão geral |
| `Super+A` | Grade de aplicativos |
| `Super+H` | Minimiza a janela |
| `Super+D` | Mostra a área de trabalho |

### Kitty

| Atalho | Ação |
|---|---|
| `Ctrl+\` | Divide lado a lado (vertical) |
| `Ctrl+=` | Divide empilhando (horizontal) |
| `Ctrl+Shift+Enter` | Novo painel |
| `Ctrl+Shift+Z` | Zoom no painel atual |
| `Ctrl+Shift+X` | Volta às divisões |
| `Ctrl+Shift+T` | Nova aba |
| `Ctrl+Shift+F5` | Recarrega o `kitty.conf` |

Os painéis abrem na mesma pasta do atual. As abas usam o estilo powerline em
azul Nord.

## Passo a passo manual

Se preferir fazer à mão (ou entender o que os scripts fazem):

1. **Pacotes:**
   `sudo apt install git curl unzip sassc libglib2.0-dev-bin python3-gi gnome-tweaks gnome-shell-extensions gnome-shell-extension-manager gnome-shell-extension-appindicator dconf-cli zsh kitty fontconfig`
2. **Tema:** `git clone https://github.com/vinceliuice/Orchis-theme && cd Orchis-theme && ./install.sh -t default -c dark`
3. **Ícones:** `git clone https://github.com/vinceliuice/Tela-icon-theme && cd Tela-icon-theme && ./install.sh blue`
4. **Cursor:** extraia `Bibata-Modern-Classic.tar.xz` (release v2.0.7 de
   `ful1e5/Bibata_Cursor`) em `~/.icons`.
5. **Fontes:** Inter (release v4.1 de `rsms/inter`, TTFs de `extras/ttf`) e as
   Nerd Font JetBrainsMono em `~/.local/share/fonts`, depois
   `fc-cache -f`.
6. **Extensões:** pelo Extension Manager, instale Dash to Dock, Blur my Shell,
   Rounded Window Corners, Just Perfection e Compiz alike Magic Lamp Effect.
   Desabilite a Ubuntu Dock (conflita com o Dash to Dock) e, se quiser, a
   Desktop Icons NG. **Desligar pelo app não basta:** as duas são ligadas pelo
   modo de sessão do Ubuntu, e só a lista `disabled-extensions` vence isso. Sem
   ela, a Ubuntu Dock continua rodando e aparecem **duas docks** na grade de
   aplicativos:
   ```bash
   gsettings set org.gnome.shell disabled-extensions "['ubuntu-dock@ubuntu.com', 'ding@rastersoft.com']"
   ```
   Confira com `gnome-extensions info ubuntu-dock@ubuntu.com` (deve dizer
   `DISABLED`). Remover o pacote pelo apt não é recomendado, porque leva junto
   os metapacotes `ubuntu-desktop`.
7. **Correção dos cantos:** veja a [seção abaixo](#cantos-arredondados--desfoque).
8. **Configurações:** os valores exatos estão em
   [`scripts/40-gnome-settings.sh`](scripts/40-gnome-settings.sh), um
   `gsettings set` por linha.
9. **Terminal:** copie [`config/kitty/kitty.conf`](config/kitty/kitty.conf) e
   [`config/starship.toml`](config/starship.toml) para `~/.config/`, instale
   Oh My Zsh e Starship e adicione `eval "$(starship init zsh)"` ao `~/.zshrc`.
10. **VS Code:** instale as extensões de
    [`config/vscode/extensions.txt`](config/vscode/extensions.txt) e copie as
    chaves de [`config/vscode/settings.json`](config/vscode/settings.json).

## Cantos arredondados + desfoque

Com o Rounded Window Corners (yilozt) e o desfoque por aplicativo do Blur my
Shell ligados na mesma janela, aparecem dois defeitos, conforme a ordem em que
as extensões carregam:

- os cantos da janela ficam **quadrados**; ou
- ao maximizar, a janela ganha uma **margem de ~20 px** e a **barra de título
  fica cortada** no topo.

**Causa:** no X11 o Rounded Window Corners aplica o efeito ao *primeiro* filho
da janela, mas o Blur my Shell insere a camada de desfoque justamente nessa
posição. O efeito acaba preso na camada errada.

**Correção** (`scripts/35-rwc-blur-fix.sh`): fazer o Rounded Window Corners
usar o *último* filho, que é a superfície real da janela (o mesmo critério que o
Blur my Shell usa). O script também impede cantos arredondados em tela cheia
quando "manter em janelas maximizadas" está ligado.

O script é idempotente, faz backup dos arquivos originais em
`~/.local/share/jpmdesk/backup/rwc-original` e não mexe em nada se a versão da
extensão for diferente (o texto original não é encontrado).

> **Importante:** depois de corrigir, reinicie o GNOME Shell. Desabilitar e
> habilitar a extensão **não** recarrega os arquivos, porque o código fica em
> cache. Se a extensão for atualizada, rode o módulo de novo:
> `./install.sh --only 35`.

## Compatibilidade

- **Ubuntu 22.04 / GNOME 42 (X11):** testado, ver abaixo.
- **Wayland:** os scripts funcionam, mas a correção dos cantos foi feita e
  testada só no X11. Para recarregar o Shell é preciso sair e entrar na sessão.
- **Ubuntu 24.04+ / GNOME 46+:** o módulo de extensões baixa automaticamente a
  versão compatível de cada uma. O Rounded Window Corners do yilozt não tem
  versão para o GNOME 45+; o script avisa e pula. Uma alternativa é o fork
  "Rounded Window Corners Reborn", mas a correção do módulo 35 não se aplica a
  ele (e talvez nem seja necessária). Não testado.
- O Kitty é forçado a X11 (`linux_display_server x11`) porque os cantos e o
  desfoque dependem disso.

## Como foi testado

| Teste | Resultado |
|---|---|
| `bash -n` em todos os scripts | OK |
| `./install.sh --check` no desktop de referência | 137 verificações, nenhuma diferença |
| `extras/organizar-apps.sh --check` no desktop de referência | Nenhuma diferença |
| `--dry-run` padrão e com os 4 presets | Nomes de tema e comandos corretos; dconf não alterado |
| Aplicação real em HOME isolado (`GSETTINGS_BACKEND=keyfile`), módulos 10, 20, 40, 50 com `PRESET=roxo` | Instalou Orchis-Purple-Dark, Tela-purple, Bibata, fontes, `kitty.conf` e Starship; `--check` em seguida sem diferenças |
| Segunda aplicação (idempotência) | Nada duplicado (ex.: `.zshrc` com uma única linha do Starship) |
| Módulos 30 e 35 em HOME isolado | Baixou as 5 extensões para o GNOME 42 e aplicou a correção; os arquivos corrigidos são idênticos aos validados visualmente no desktop |
| Cantos e desfoque (manual, com capturas de tela) | Restaurada: cantos arredondados. Maximizada: rente às laterais, título inteiro. Tela cheia: rente nos 4 cantos. Desfoque ativo no Kitty |

**Não testado de ponta a ponta:** o módulo 00 (precisa de sudo), a aplicação
real do módulo 60 (o `code` conversa com o VS Code aberto, então não dá para
isolar; o `--check` dele passou) e os presets em um desktop real (só em
`--dry-run` e em HOME isolado).

## Fora do escopo (por enquanto)

- **Wallpaper:** não incluído (direitos da imagem). Use
  `WALLPAPER=/caminho/da/imagem.jpg ./install.sh --only 40`.
- **Tela de boot (Plymouth) e menu do GRUB:** ficam no padrão do Ubuntu.
- **Apps favoritos da dock:** são pessoais. Use as configurações do GNOME ou
  `gsettings set org.gnome.shell favorite-apps "[...]"`.
