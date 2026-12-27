# PREGO A FUNDO

**[Página oficial / Official website](https://mmmpt.github.io/prego-a-fundo-zx-spectrum/)** · **[Jogar online / Play online](https://mmmpt.github.io/prego-a-fundo-zx-spectrum/web/)** · **[Downloads / Releases](https://github.com/MmmPT/prego-a-fundo-zx-spectrum/releases)**

Jogo de corridas para **ZX Spectrum 128K**, com estrada em 3D, lombas, quatro cenários e uma música por nível, a tocar ao mesmo tempo que o motor.

![Corrida](media/corrida.gif)

**Vídeo de apresentação (46 s, com som):** [media/prego-a-fundo-apresentacao.mp4](media/prego-a-fundo-apresentacao.mp4)

| | | |
|---|---|---|
| ![Menu](media/menu.png) | ![Prado](media/1-prado.png) | ![Deserto](media/2-deserto.png) |
| ![Neve](media/3-neve.png) | ![Noite](media/4-noite.png) | ![Loading animado](media/loading.png) |

## Jogar

| Ficheiro | Para quê |
|---|---|
| [`jogo/prego-a-fundo-animado.tap`](https://github.com/MmmPT/prego-a-fundo-zx-spectrum/releases/download/v1.1/prego-a-fundo-animado.tap) | Cassete com loading animado. Carrega em cerca de 8 minutos, em tempo real. |
| [`jogo/prego-a-fundo.tap`](https://github.com/MmmPT/prego-a-fundo-zx-spectrum/releases/download/v1.1/prego-a-fundo.tap) | Cassete normal. Funciona com o carregamento rápido dos emuladores. |
| [`jogo/prego-a-fundo.sna`](https://github.com/MmmPT/prego-a-fundo-zx-spectrum/releases/download/v1.1/prego-a-fundo.sna) | Snapshot: abre logo no jogo. |
| [`web/index.html`](https://mmmpt.github.io/prego-a-fundo-zx-spectrum/web/) | Joga-se no browser, no telemóvel ou no computador. |

É preciso um Spectrum de **128K**, ou um emulador nesse modo.

A cassete animada usa um carregador próprio. No emulador, desliga o carregamento instantâneo ("fast load" ou "flash load") se quiseres ver a animação.

### Comandos

As teclas de origem são **O** e **P** para virar, **Q** para acelerar e **A** para travar. No menu:

1. Teclado
2. Joystick Kempston
3. Joystick Sinclair
4. Redefinir teclas
5. Som: música e motor (o de origem) ou só o motor
6. Dificuldade: fácil, normal ou difícil

**0** começa o jogo. Durante a corrida, **M** liga e desliga a música.

### Músicas

Todas de **Mário Viegas**.

| Nível | Música |
|---|---|
| Menu | Engine Speed |
| Prado | Racing Rock |
| Deserto | Desert Rider |
| Neve | Frozen Speed |
| Noite | Loaded Road Night |
| Final do jogo | Champions Lap |

### Regras

- Chega à meta de cada nível antes de o tempo acabar. Se acabar, é **game over**.
- Carro **amarelo**: vai mudar de faixa, e pisca antes de o fazer. **Branco** e **azul** nunca mudam.
- As setas ao lado do tempo avisam das curvas apertadas. Convém travar.

| Tempo | Fácil | Normal | Difícil |
|---|---|---|---|
| Prado | 70 s | 59 s | 56 s |
| Deserto | 72 s | 61 s | 58 s |
| Neve | 79 s | 68 s | 65 s |
| Noite | 89 s | 78 s | 75 s |

### Pontuação

| O que fazes | Pontos |
|---|---:|
| Andar, por segundo | +10 |
| Acelerar, por segundo | +25 |
| Travar, por segundo | +5 |
| Choque com carro amarelo | −50 |
| Choque com carro branco ou azul | −25 |
| Terceiro choque no mesmo nível, extra | −100 |
| Cada segundo que sobra na meta | +20 |
| Nível sem choques | +100 |
| Jogo perfeito: 4 níveis sem choques | +500 |

Parado não somas pontos. Só contam os choques com carros, não os toques na berma, e a pontuação nunca desce abaixo de zero.

## Como funciona

- **Estrada:** 160 vistas desenhadas de antemão (5 inclinações, 4 curvas e a reta, 8 fases de movimento), montadas com blocos de 8×8 partilhados. As curvas para o outro lado são o espelho destas.
- **Cenários:** cada nível é guardado como diferença em relação ao primeiro, comprimido em ZX0 nos bancos de memória do 128K.
- **Ecrã:** só são redesenhados os blocos que mudam. O jogo anda a cerca de 22 imagens por segundo.
- **Som:** três vozes no chip AY. A música tem três: melodia, baixo com bateria, e acompanhamento. Durante a corrida, o motor fica com a terceira e os pratos passam para a segunda.
- **Loading animado:** a animação corre dentro dos tempos de espera da leitura da cassete.

## Compilar

Precisas de Linux ou macOS com Python 3 (`numpy` e `Pillow`), Node.js, git e um compilador de C/C++. Os desenhos das letras usam a fonte DejaVu Sans Bold, procurada em `/usr/share/fonts/truetype/dejavu/` (no Debian e no Ubuntu é o pacote `fonts-dejavu-core`).

```sh
./setup.sh   # só da primeira vez: descarrega e compila as ferramentas
./build.sh   # compila tudo para jogo/ e web/
```

| Em `src/` | |
|---|---|
| `rota128.asm` | O jogo, em assembly Z80 |
| `conv.py` | Estrada, cenários, carros e efeitos |
| `menu.py`, `fim.py` | Menu e ecrã de parabéns |
| `musicas/`, `musica.py` | As seis músicas e o conversor. Os `.csv` são os registos originais do AY, para comparar imagem a imagem. |
| `carrega.asm`, `carrega.py`, `tapa.py` | Loading animado |
| `tap.py`, `page.py` | Cassete normal e página |
| `emu.js`, `run.js`, `testes.js`, `load.js` | Emulador e testes automáticos |
| `trail.js`, `trailer.py`, `som.py` | Gravação do vídeo de apresentação |

Os testes correm dentro de `src/`, depois de compilar: `node testes.js 5 test` e `node load.js`.

"Rota 128" era o nome de trabalho, e ficou nos ficheiros do código.

## Estado

Testado em emulação. **Ainda não foi experimentado num Spectrum verdadeiro.**

## Créditos

Músicas do jogo e do vídeo: **Mário Viegas**.

Código feito com a ajuda do Claude (IA). Estrada 3D baseada na técnica BX3D.

Usa o ZX0, de Einar Saukas, e o Z80.js, de Molly Howell. As licenças estão em [LICENCAS-TERCEIROS.md](LICENCAS-TERCEIROS.md). É compilado com o sjasmplus.

2026 MmmPT

## English

**Prego a Fundo** is a pseudo-3D racing game for the ZX Spectrum 128K by MmmPT (2026). Race through four environments: meadow, desert, snow and night. Reach each finish line before time runs out. The game supports keyboard, Kempston and Sinclair joysticks, redefinable keys, three difficulty levels and AY music alongside engine sounds.

Default controls: O/P steer, Q accelerates, A brakes; 0 starts the game and M toggles music. Yellow cars signal before changing lanes; white and blue cars stay in their lanes. The arrows beside the timer warn of sharp turns.

| Scoring | Points |
|---|---:|
| Driving, per second | +10 |
| Accelerating, per second | +25 |
| Braking, per second | +5 |
| Hitting a yellow car | −50 |
| Hitting a white or blue car | −25 |
| Third crash in the same level, extra | −100 |
| Each second left at the finish | +20 |
| Level without crashes | +100 |
| Perfect game: 4 levels without crashes | +500 |

Standing still earns nothing. Only collisions with cars count, and the score never drops below zero.

Download the normal TAP, animated-loading TAP or SNA snapshot from the releases, or play in your browser. The animated tape takes about 8 minutes in real time; disable fast or flash loading to see the animation. Requires 128K mode. Tested in emulation; not yet tested on real hardware. Game and trailer music by **Mário Viegas**. Code written with the help of Claude (AI). 3D road based on the BX3D technique. See the Portuguese instructions above for building the game and third-party credits.
