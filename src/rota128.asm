; PREGO A FUNDO (nome de trabalho: ROTA 128) - corrida pseudo-3D para ZX Spectrum 128K
; Vistas 3D pre-calculadas em blocos 8x8 partilhados (ideia inspirada no BX3D de Benj Edwards)
; bancos: 0=blocos A, 4=blocos B, 1/3/6=mapas das 160 vistas, 0/4/6/7=niveis comprimidos (ZX0), 5=ecra, 2=codigo
  device ZXSPECTRUM128
CUR   equ $8000
SHOWN equ $8200
STACK equ $6000
TA    equ $C000        ; bancos 0 e 4: 3 conjuntos (descida, plano, subida) x 9 paginas
TMIR  equ $DB00        ; os mesmos, espelhados
BUF   equ $47C0        ; descompressao: usa o ecra, tapado a preto
REVT  equ $8000        ; tabela temporaria de espelho
PC1   equ 139          ; blocos reservados ao carro do jogador (2 x 28)
PC2   equ 167
  org $6000
load:                   ; entrada da cassete
  di
  ld sp,STACK
  ld a,$10              ; existe paginacao?
  call pg
  ld (hl),$55
  ld a,$11
  call pg
  ld (hl),$AA
  ld a,$10
  call pg
  ld a,(hl)
  cp $55
  jr nz,.no
  ld hl,blocks
.b:
  ld a,(hl)
  or a
  jp z,start
  inc hl
  push hl
  call pg
  pop hl
  ld e,(hl)
  inc hl
  ld d,(hl)
  push de
  pop ix
  inc hl
  ld e,(hl)
  inc hl
  ld d,(hl)
  inc hl
  push hl
  ld a,$FF
  scf
  call $0556            ; LD-BYTES da ROM
  di
  pop hl
  jr c,.b
.no: ld a,2
  out ($FE),a
  jr .no
pg: ld bc,$7FFD
  out (c),a
  ld hl,$C000
  ret
blocks:
  db $10
  dw $F600,BLEN0
  db $14
  dw $F600,BLEN4
  db $11
  dw $C000,BLEN1
  db $13
  dw $C000,BLEN3
  db $16
  dw $C000,BLEN6
  db $17
  dw $C000,BLEN7
  db $10
  dw $C000,MLEN2+MLEN3
  db 0

start:
  di
  ld sp,STACK
  xor a
  out ($FE),a
  ld hl,$4000
  ld de,$4001
  ld bc,6143
  ld (hl),a
  ldir
  ld hl,$5800
  ld de,$5801
  ld (hl),7
  ld bc,767
  ldir
  ld hl,IMT
  ld de,IMT+1
  ld bc,256
  ld (hl),high IMJ
  ldir
  ld a,$C3
  ld (IMJ),a
  ld hl,isr
  ld (IMJ+1),hl
  ld a,high IMT
  ld i,a
  im 2
  ld a,$10              ; musicas do menu e do final: do banco 0 para a RAM livre
  call pg
  ld de,$5B00
  ld bc,MLEN2
  ldir
  ld de,$BF02
  ld bc,MLEN3
  ldir
  ld a,$FF
  ld (panold),a
  ei
  xor a
  ld (level),a
  call loadlevel
  jp title

; ------------------------------------------------ carrega o nivel (level): 7 conjuntos de blocos
loadlevel:
  call blackout
  ld hl,REVT            ; tabela de bits ao contrario
.rt:
  ld a,l
  ld b,8
.rb: rrca
  rl c
  djnz .rb
  ld (hl),c
  inc l
  jr nz,.rt
  xor a
.set:
  ld (lset),a
  xor a                 ; o nivel 1 serve de dicionario aos outros
  call packaddr
  ld de,BUF
  call dzx0
  ld hl,BUF
  ld a,(level)
  or a
  jr z,.have
  push de
  call packaddr
  pop de
  push de
  call dzx0
  pop hl
.have:
  push hl
  ld a,(lset)           ; destino e quantidade
  ld l,a
  ld h,0
  ld e,l
  ld d,h
  add hl,hl
  add hl,de
  ld de,dests
  add hl,de
  ld a,(hl)
  call setbank
  inc hl
  ld d,(hl)
  inc hl
  ld c,(hl)
  pop hl
  ld e,0
  ld a,(lset)
  cp 6
  ld a,27
  jr nz,.mo
  ld a,9
.mo: add a,d
  ld b,a                ; b = pagina espelhada
.tile:
  push bc
  push de
  ld a,8
.ln:
  ex af,af'
  ld a,(hl)
  inc hl
  ld (de),a
  push hl
  ld l,a
  ld h,high REVT
  ld a,(hl)
  ld h,b
  ld l,e
  ld (hl),a
  pop hl
  inc d
  inc b
  ex af,af'
  dec a
  jr nz,.ln
  pop de
  pop bc
  inc e
  dec c
  jr nz,.tile
  ld a,d                ; atributos
  add a,8
  ld d,a
  ld c,e
  ld b,0
  ld e,b
  ldir
  ld a,(lset)
  inc a
  cp 7
  jr nz,.set
  xor a
  ld (pkey+2),a
  dec a
  ld (pkey),a
  ld (panold),a
  ld a,1
  ld (group),a
  jp invalidate
dests: db 0,high TA,231, 0,(high TA)+9,231, 0,(high TA)+18,231
  db 4,high TA,207, 4,(high TA)+9,207, 4,(high TA)+18,207, 4,high TC,139
packaddr:               ; a=nivel, (lset) -> pagina o banco, hl=dados
  add a,a
  add a,a
  add a,a
  ld hl,lset
  add a,(hl)
  ld l,a
  ld h,0
  ld e,l
  ld d,h
  add hl,hl
  add hl,de
  ld de,packtab
  add hl,de
  ld a,(hl)
  call setbank
  inc hl
  ld a,(hl)
  inc hl
  ld h,(hl)
  ld l,a
  ret
blackout:               ; tapa e limpa tudo menos as linhas 0-5
  ld hl,$58C0
  ld de,$58C1
  ld bc,575
  ld (hl),0
  ldir
  ret
clearall:
  ld hl,$5800
  ld de,$5801
  ld bc,767
  ld (hl),0
  ldir
clearpix:
  ld hl,$4000
  ld de,$4001
  ld bc,6143
  ld (hl),0
  ldir
  ret
; monta o ecra de jogo: ceu do nivel, painel e barra
scene:
  call clearall
  ld a,7
  ld (lset),a
  ld a,(level)
  call packaddr
  ld de,$4800
  call dzx0
  ld hl,$4800
  ld c,16
.sl:
  call scraddr
  push bc
  ld bc,32
  ldir
  pop bc
  inc c
  ld a,c
  cp 64
  jr nz,.sl
  ld de,$5840            ; atributos: linhas 2-9
  ld bc,256
  ldir
  ld hl,$4800
  ld de,$4801
  ld bc,4095
  ld (hl),0
  ldir
  ld hl,hudat           ; cores do painel: (quantas, cor)
  ld de,$5800
.h1:
  ld a,(hl)
  or a
  jr z,.h2
  ld b,a
  inc hl
  ld a,(hl)
  inc hl
.h3: ld (de),a
  inc de
  djnz .h3
  jr .h1
.h2:
  ld hl,$5AC0           ; linha 22: textos; linha 23: barra
  ld b,32
.h4: ld (hl),7
  inc hl
  djnz .h4
  ld b,32
.h5: ld (hl),$44
  inc hl
  djnz .h5
  ld a,255
  ld (panold),a
  call invalidate
  ld hl,tHud
  ld de,$4001
  call print
  ld hl,tPts
  ld de,$4019
  call print
  ld a,255
  ld (told),a
  ; barra de progresso: linha fina com a meta em xadrez
  ld hl,$53E1
  ld b,30
.l2: ld (hl),255
  inc l
  djnz .l2
  ld hl,$50FF
  ld b,4
.fl: ld (hl),$CC
  inc h
  ld (hl),$CC
  inc h
  ld a,(hl)
  ld (hl),$33
  inc h
  ld (hl),$33
  inc h
  dec b
  djnz .fl
  ret
hudat:
  db 9,$05, 4,$46, 6,$46, 4,$46, 9,$05
  db 9,$47, 4,$46, 6,$46, 4,$46, 9,$47
  db 0
  include "dzx0_standard.asm"

; ------------------------------------------------ percurso do jogo
title:
; ---- menu
menu:
  ld a,4
  ld (playing),a
  xor a
  ld (level),a
  ld h,a
  ld l,a
  ld (score0),hl
  call clearall
  ld a,7
  call setbank
  ld hl,MENUZ
  ld de,$4000
  call dzx0
  ld hl,menutxt
  call textlist
  ld hl,(record)
  ld de,$50EC
  call dec5
  call showsel
  call nokey
  ld hl,900             ; sem mexer ~18 s: demonstracao
  ld (idle),hl
.lp:
  halt
  ld hl,(idle)
  dec hl
  ld (idle),hl
  ld a,h
  or l
  jr z,demo
  call showsel
  call getkeys          ; 0, ENTER ou fogo comecam
  ld a,(keys)
  bit 4,a
  jp nz,newlevel
  call anykey
  cp 15                 ; 1..5 = indices 15..19
  jr c,.lp
  cp 24
  jr z,.dif
  cp 20
  jr nc,.lp
  sub 15
  cp 3
  jr c,.ctl
  jr z,.redef
  ld a,(mute)           ; 5: som da corrida
  or a
  jr nz,.unm
  ld a,(msel)
  inc a
  and 1
  ld (msel),a
.unm:
  xor a
  ld (mute),a
  inc a
  ld (mrst),a
  jr .again
.dif:
  ld hl,dif             ; 6: facil, normal, dificil
  inc (hl)
  ld a,(hl)
  cp 3
  jr c,.again
  ld (hl),0
  jr .again
.ctl:
  ld (ctl),a
.again:
  call showsel
  call nokey
  ld hl,900
  ld (idle),hl
  jr .lp
.redef:
  call redefine
  jp menu

; ---- demonstracao: o jogo anda sozinho ate alguem tocar numa tecla
demo:
  xor a
  ld (playing),a
  call reset
  call scene
  ld hl,tTitle
  ld de,$4043
  call band
  ld hl,tPress
  ld de,$50C0
  call print
  ld hl,450
  ld (idle),hl
.lp:
  call frame
  ld hl,(idle)
  dec hl
  ld (idle),hl
  ld a,h
  or l
  jp z,menu
  ld a,(keys)
  or a
  jp nz,menu
  call anykey
  inc a
  jr z,.lp
  jp menu

; ---- redefinir: esquerda, direita, acelerar, travar
redefine:
  call clearall
  ld hl,redtxt
  call textlist
  call nokey
  xor a
.k:
  ld (rk),a
  add a,a               ; realca a linha
  add a,a
  add a,a
  add a,a
  add a,a
  add a,a
  ld l,a
  ld h,$59
  ld de,$20
  add hl,de
  push hl
  ld b,32
.hl: ld (hl),$47
  inc l
  djnz .hl
.wt:
  halt
  call anykey
  cp 255
  jr z,.wt
  cp 20                 ; 0, ENTER e M estao reservadas
  jr z,.wt
  cp 30
  jr z,.wt
  cp 37
  jr z,.wt
  ld c,a
  ld a,(rk)             ; repetida?
  or a
  jr z,.ok
  ld b,a
  ld hl,keymap
.rp: ld a,(hl)
  cp c
  jr z,.wt
  inc hl
  djnz .rp
.ok:
  ld a,(rk)
  ld e,a
  ld d,0
  ld hl,keymap
  add hl,de
  ld (hl),c
  pop hl                ; escreve o nome ao lado
  ld b,32
  push hl
.h2: ld (hl),$46
  inc l
  djnz .h2
  pop hl
  ld a,l
  add a,19
  ld e,a
  ld d,$48
  ld a,c
  call keyname
  call nokey
  ld a,(rk)
  inc a
  cp 4
  jr nz,.k
  xor a
  ld (ctl),a
  ld b,40
.w: halt
  djnz .w
  ret
keyname:                ; a=indice de = ecra
  ld hl,wEnt
  cp 30
  jp z,print
  ld hl,wShf
  or a
  jp z,print
  ld hl,wSpc
  cp 35
  jp z,print
  ld hl,wSym
  cp 36
  jp z,print
  ld c,a
  ld b,0
  ld hl,keychr
  add hl,bc
  ld a,(hl)
  jp putc
keychr: db "?ZXCVASDFGQWERT1234509876POIUY?LKJH??MNB"
wEnt: db "ENTER",0
wShf: db "SHIFT",0
wSpc: db "ESPACO",0
wSym: db "SYMBOL",0

; realca o controlo escolhido (a piscar) e o estado da musica
showsel:
  ld hl,$5922
  ld a,(ctl)
  ld c,a
  ld b,3
.r:
  ld a,$47
  dec c
  bit 7,c
  jr z,.n
  ld a,c
  inc a
  ld a,$47
  jr nz,.n
  ld a,$C6
.n:
  push hl
  push bc
  ld b,21
.f: ld (hl),a
  inc hl
  djnz .f
  pop bc
  pop hl
  ld de,64
  add hl,de
  djnz .r
  ld a,(mute)
  or a
  ld a,0
  jr nz,.m
  ld a,(msel)
.m:
  add a,a               ; nomes de 15 bytes
  ld e,a
  add a,a
  add a,a
  add a,a
  sub e
  srl e
  add a,e
  ld e,a
  ld d,0
  ld hl,wSom
  add hl,de
  ld de,$5028
  call print
  ld de,$5070
prdif:                  ; escreve a dificuldade em de
  ld a,(dif)
  add a,a
  add a,a
  add a,a
  ld c,a
  ld b,0
  ld hl,wDif
  add hl,bc
  jp print
wSom:
  db "SO MOTOR      ",0
  db "MUSICA E MOTOR",0

textlist:               ; lista: cor, endereco de ecra, texto,0 ... 255
  ld a,(hl)
  inc hl
  cp 255
  ret z
  ld c,a
  ld e,(hl)
  inc hl
  ld d,(hl)
  inc hl
  push de
  push bc
  call print
  pop bc
  pop de
  inc hl
  push hl
  ld a,d                ; linha de atributos
  rrca
  rrca
  rrca
  and 3
  or $58
  ld h,a
  ld a,e
  and $E0
  add a,2
  ld l,a
  ld b,20
.a: ld (hl),c
  inc hl
  djnz .a
  pop hl
  jr textlist
menutxt:
  db $47
  dw $4822
  db "1 TECLADO",0
  db $47
  dw $4862
  db "2 JOYSTICK KEMPSTON",0
  db $47
  dw $48A2
  db "3 JOYSTICK SINCLAIR",0
  db $45
  dw $48E2
  db "4 REDEFINIR TECLAS",0
  db $45
  dw $5022
  db "5 SOM",0
  db $45
  dw $5062
  db "6 DIFICULDADE",0
  db $44
  dw $50A2
  db "0 COMECAR",0
  db $46
  dw $50E2
  db "RECORDE",0
  db 255
redtxt:
  db $46
  dw $4066
  db "REDEFINIR TECLAS",0
  db $05
  dw $4824
  db "ESQUERDA",0
  db $05
  dw $4864
  db "DIREITA",0
  db $05
  dw $48A4
  db "ACELERAR",0
  db $05
  dw $48E4
  db "TRAVAR",0
  db 255

newrec:                 ; guarda o recorde
  ld hl,(record)
  ld de,(score)
  or a
  sbc hl,de
  ret nc
  ld (record),de
  ret
nokey:                  ; espera que larguem tudo
  halt
  call getkeys
  ld a,(keys)
  or a
  jr nz,nokey
  call anykey
  inc a
  jr nz,nokey
  ret
anykey:                 ; a = indice da tecla (meia-fila*5+bit) ou 255
  ld bc,$FEFE
  ld e,0
.r:
  in a,(c)
  cpl
  and 31
  jr nz,.f
  ld a,e
  add a,5
  ld e,a
  rlc b
  jr c,.r
  ld a,255
  ret
.f: rrca
  jr c,.g
  inc e
  jr .f
.g: ld a,e
  ret

; ---- apresentacao de cada nivel
newlevel:
  ld a,3
  ld (playing),a
  call clearall
  call card
  call loadlevel        ; no maximo ~1 s
  call clearpix
  call card
  ld b,110              ; mostra o nome do nivel ~2 s e segue sozinho
.w1: halt
  djnz .w1
retry:
  call reset
  call scene
  call lights
  ld a,1
  ld (playing),a
.g:
  call frame
  ld a,(won)
  or a
  jr nz,win
  ld a,(tleft)
  or a
  jr nz,.g
; ---- tempo esgotado
  call newrec
  ld a,2
  ld (playing),a
  call warning.off
  ld hl,tOver
  ld de,$4047
  call band
  ld hl,tRetry
  ld de,$50C0
  call print
  ld b,40
.w: push bc
  call frame
  pop bc
  djnz .w
.rel:                   ; primeiro larga os comandos; depois, qualquer tecla volta ao menu
  call frame
  ld a,(keys)
  or a
  jr nz,.rel
  jp win.er
; ---- meta
win:
  ld a,2
  ld (playing),a
  call warning.off
  ld hl,seqwin
  call play
  ld hl,tWin
  ld de,$4043
  call band
.st:
  call frame            ; o carro para
  ld hl,(spd)
  ld a,h
  or l
  jr nz,.st
.bn:
  ld a,(tleft)          ; tempo que sobrou -> pontos
  or a
  jr z,.bd
  dec a
  ld (tleft),a
  ld hl,(score)
  ld de,20
  add hl,de
  ld (score),hl
  ld a,2
  ld (tickle),a
  call frame
  jr .bn
.bd:
  call bonus
  call newrec
  ld b,30
.w: push bc
  call frame
  pop bc
  djnz .w
  ld hl,(score)
  ld (score0),hl
  ld a,(level)
  inc a
  and 3
  ld (level),a
  jp nz,newlevel
; ---- fim do jogo
  ld a,6
  ld (playing),a
  call clearall
  ld a,7
  call setbank
  ld hl,FIMZ
  ld de,$4000
  call dzx0
  ld hl,(score)
  ld de,$50B1
  call dec5
  ld de,$50D3
  call prdif
  ld hl,(record)
  ld de,(score)
  or a
  sbc hl,de
  ld hl,tRec
  jr z,.nr
  ld hl,tEnd2
.nr:
  ld de,$50E9
  call print
  call nokey
.fl:
  halt
  ld hl,idle
  inc (hl)
  ld a,(hl)
  and 7
  call z,festa
  call getkeys
  ld a,(keys)
  or a
  jr nz,.ex
  call anykey
  inc a
  jr z,.fl
  jr .ex
.er:
  call frame
  call anykey
  inc a
  jr nz,.er
.e:
  call frame
  ld a,(keys)
  or a
  jr nz,.ex
  call anykey
  inc a
  jr z,.e
.ex:
  xor a
  ld (level),a
  call clearall
  call loadlevel
  jp title

festa:                  ; confetis: roda as cores 2 a 5; chamas: amarelo/vermelho
  ld hl,$58A0
  ld bc,$2001
  ld d,9
.l:
  ld a,(hl)
  cp $42
  jr c,.s
  cp $46
  jr nc,.s
  inc a
  cp $46
  jr nz,.w
  ld a,$42
.w: ld (hl),a
.s: inc hl
  djnz .l
  ld b,32
  dec d
  jr nz,.l
  ld hl,$5A4E
  ld b,4
.c: ld a,(hl)
  xor 4
  ld (hl),a
  inc hl
  djnz .c
  ret

card:                   ; "FASE n", nome, objetivo
  ld hl,$5800
  ld b,64
.a: ld (hl),$46
  inc hl
  djnz .a
  ld b,64
.b: ld (hl),$47
  inc hl
  djnz .b
  ld b,64
.c: ld (hl),$45
  inc hl
  djnz .c
  ld hl,tFase
  ld de,$400A
  call bigprint
  ld a,(level)
  add a,'1'
  ld (tNum),a
  ld hl,tNum
  call bigprint
  call levinfo
  push hl
  ld de,$4040
  call bigprint         ; nome (centrado com espacos)
  ld hl,tGoal
  ld de,$40A3
  call print
  pop hl
  ld de,17
  add hl,de
  call dift
  ld l,a
  ld h,0
  ld de,$40B3
  jp dec2
; ---------------------------------------------------------------- semaforo da partida
lights:
  ld a,5
  ld (playing),a
  call buildview        ; mostra a grelha parada
  call sprites
  call drawcells
  call drawpano
  call hud
  call hud
  ld hl,$484B           ; caixa preta: linhas 10-13, colunas 11-20
  ld c,4
.row:
  push hl
  ld e,8
.ln:
  push hl
  ld (hl),$80
  inc l
  ld b,8
.z: ld (hl),0
  inc l
  djnz .z
  ld (hl),1
  pop hl
  inc h
  dec e
  jr nz,.ln
  pop hl
  ld a,l
  add a,32
  ld l,a
  dec c
  jr nz,.row
  ld hl,$484B
  call .bar
  ld hl,$4FAB
  call .bar
  ld hl,$594B
  ld c,4
.at:
  ld b,10
.a2: ld (hl),7
  inc hl
  djnz .a2
  ld de,22
  add hl,de
  dec c
  jr nz,.at
  ld hl,seqgo
  call play
  xor a                 ; vermelho, amarelo, verde
.st:
  ld (lamp),a
  ld c,0
.lp:
  push bc
  call .draw
  pop bc
  inc c
  ld a,c
  cp 3
  jr nz,.lp
  ld a,(lamp)
  cp 2
  ld b,50
  jr nz,.w
  ld b,12
.w: halt
  djnz .w
  ld a,(lamp)
  inc a
  cp 3
  jr nz,.st
  xor a
  ld (fcnt),a
  jp invalidate         ; a proxima imagem repoe a estrada
.bar:
  ld b,10
.b1: ld (hl),255
  inc l
  djnz .b1
  ret
.draw:                  ; c = lampada 0-2
  ld a,c
  add a,a
  add a,c
  ld b,a                ; coluna = 12 + 3*c
  ld hl,lampcol
  ld e,c
  ld d,0
  add hl,de
  ld a,(lamp)
  cp c
  ld a,(hl)
  ld hl,lampon
  jr z,.on
  ld a,7
  ld hl,lampoff
.on:
  push hl
  ld h,$59
  ld l,a
  ld a,b
  add a,$6C
  ld c,l
  ld l,a
  ld (hl),c
  inc l
  ld (hl),c
  add a,32
  ld l,a
  ld (hl),c
  inc l
  ld (hl),c
  pop hl
  ld a,b
  add a,$6C
  ld e,a
  ld d,$48
  ld c,16
.dl:
  ld a,(hl)
  ld (de),a
  inc hl
  inc e
  ld a,(hl)
  ld (de),a
  inc hl
  dec e
  inc d
  dec c
  ret z
  ld a,c
  cp 8
  jr nz,.dl
  ld d,$48
  ld a,e
  add a,32
  ld e,a
  jr .dl
lampcol: db $42,$46,$44
lamp:   db 0
lampon:
 db 0,0,15,240,31,248,63,252,113,254,113,254,113,254,127,254,127,254,127,254,127,254,127,254,63,252,31,248,15,240,0,0
lampoff:
 db 0,0,15,240,24,24,48,12,96,6,64,2,64,2,64,2,64,2,64,2,64,2,96,6,48,12,24,24,15,240,0,0

dift:                   ; a = (hl) + folga da dificuldade
  push hl
  ld a,(dif)
  ld e,a
  ld d,0
  ld c,(hl)
  ld hl,tfolga
  add hl,de
  ld a,(hl)
  add a,c
  pop hl
  ret
levinfo:                ; hl = ficha do nivel (24 bytes)
  ld a,(level)
  add a,a
  add a,a
  add a,a
  ld l,a
  ld h,0
  ld d,h
  ld e,l
  add hl,hl
  add hl,de
  ld de,levels
  add hl,de
  ret
band:                   ; mensagem grande nas linhas 2-3
  push hl
  push de
  ld hl,$5840
  ld b,64
.a: ld (hl),$47
  inc hl
  djnz .a
  ld hl,$4040
  ld c,8
.r: push hl
  ld b,64
  xor a
.b: ld (hl),a
  inc hl
  djnz .b
  pop hl
  inc h
  dec c
  jr nz,.r
  pop de
  pop hl
  jp bigprint
levels:                 ; nome (16+0), tempo, comprimento, passo da barra, pista, rivais
LVL macro nm,tm,ln,tr,rv
  db nm,0
  db tm
  dw ln
  db ln/240
  dw tr
  db rv
  endm
  LVL "     PRADO      ",T1,L1,track1,0
  LVL "    DESERTO     ",T2,L2,track2,16
  LVL "      NEVE      ",T3,L3,track3,48
  LVL "     NOITE      ",T4,L4,track4,64

reset:
  ld hl,vars0
  ld de,vars
  ld bc,varsend-vars
  ldir
  ld hl,(score0)
  ld (score),hl
  ld a,(level)
  inc a
  ld (stage),a
  call levinfo
  ld de,17
  add hl,de
  call dift
  ld (tleft),a
  inc hl
  ld e,(hl)
  inc hl
  ld d,(hl)
  ld (dleft),de
  inc hl
  ld a,(hl)
  ld (pstep),a
  inc hl
  ld e,(hl)
  inc hl
  ld d,(hl)
  ld (trkp),de
  ld (trk0),de
  inc hl
  ld c,(hl)             ; rivais mais rapidos em cada nivel (bits 0-2 = cor)
  ld b,3
  ld hl,riv+2
.r:
  ld a,(hl)
  and 7
  ld e,a
  ld a,(hl)
  and $F8
  add a,c
  and $F8
  or e
  jr nc,.n
  nop
.n: ld (hl),a
  ld de,5
  add hl,de
  djnz .r
  ret

pano:   incbin "pano.bin"
font:   incbin "font.bin"
rivals: incbin "rivals.bin"
flame:  incbin "flame.bin"
swprob: db 0,1,2,3, 1,2,4,5, 2,4,5,6
tfolga: db 14,3,0
wDif:   db "FACIL  ",0,"NORMAL ",0,"DIFICIL",0
dif:    db 1
wph:  db 0
wacc: db 0
vib6: db 0,1,1,0,-1,-1
vib8: db 0,1,2,1,0,-1,-2,-1
mch:  ds MCL*3
mins: dw 0
mnl:  db 0
mcur: db 0
  display "livres em baixo: ",/D,$8000-$
  assert $<=$8000
  org $8400
TC:     ds $900
  ds $900
player: incbin "player.bin"
brk:    incbin "brk.bin"
  include "gen.inc"
  include "musicas.inc"
isr:
  push af
  push bc
  push de
  push hl
  ld hl,fcnt
  inc (hl)
  ld a,(playing)
  dec a
  jr nz,.x
  call pontos
  ld hl,sub50
  dec (hl)
  jr nz,.x
  ld (hl),50
  ld hl,tleft
  ld a,(hl)
  or a
  jr z,.x
  dec (hl)
  ld a,(hl)
  dec a                 ; 5 a 1
  cp 5
  jr nc,.x
  ld a,8
  ld (bipt),a
.x:
  call music
  pop hl
  pop de
  pop bc
  pop af
  ei
  ret

; ---------------------------------------------------------------- musica (canal A melodia, B baixo+bateria, C motor/acompanhamento)
music:
  ld hl,(jptr)          ; ha uma sequencia curta a tocar?
  ld a,h
  or a
  jp z,.normal
  ld a,(jcnt)
  or a
  jr nz,.jrun
  ld a,(hl)
  or a
  jr nz,.jnew
  ld (jptr+1),a         ; fim: a musica escolhida recomeca
  inc a
  ld (mrst),a
  ret
.jnew:
  ld (jcnt),a
  ld (jlen),a
  inc hl
  ld de,ay
  ld b,3
.jn:
  ld a,(hl)
  inc hl
  push hl
  push de
  ld c,a
  call period
  pop de
  ld a,l
  ld (de),a
  inc de
  ld a,h
  ld (de),a
  inc de
  ld a,b                ; guarda se ha nota
  ld hl,jon
  add a,l
  ld l,a
  jr nc,.jo
  inc h
.jo: ld (hl),c
  pop hl
  djnz .jn
  ld (jptr),hl
.jrun:
  ld a,(jcnt)
  ld b,a
  dec a
  ld (jcnt),a
  jr z,.jv              ; ultimo instante em silencio, para separar notas
  ld a,(jlen)
  sub b
  srl a
  srl a
  srl a
  ld c,a
  ld a,14
  sub c
  cp 9
  jr nc,.jv
  ld a,9
.jv:
  ld c,a
  ld hl,ay+8
  ld de,jon+3
  ld b,3
.jw:
  ld a,(de)
  or a
  jr z,.j0
  ld a,c
.j0: ld (hl),a
  inc hl
  dec de
  djnz .jw
  ld c,$38
  ld a,c
  ld (ay+7),a
  jp .send
.normal:
  push ix
  ld a,$38
  ld (ay+7),a
  xor a
  ld (ay+8),a
  ld (ay+9),a
  ld (ay+10),a
  ld a,(mute)
  or a
  jr nz,.nom
  ld a,(msel)
  or a
  jr z,.nom
  call calada           ; cartao, luzes e nivel ganho: silencio
  jr z,.nom
  ld c,0                ; menu: 0; niveis: 1 a 4; ecra final: 5
  ld a,(playing)
  or a
  jr z,.trk
  cp 4
  jr z,.trk
  ld c,5
  cp 6
  jr z,.trk
  ld a,(level)
  inc a
  ld c,a
.trk:
  ld hl,mcur
  ld a,(hl)
  cp c
  jr z,.mesma
  ld (hl),c
  ld a,1
  ld (mrst),a
.mesma:
  call tune
  jr .eng
.nom:
  ld a,1
  ld (mrst),a
.eng:
  ld a,(playing)        ; na corrida o canal C e' sempre do motor
  dec a
  jr nz,.fx
  ld de,(spd)
  sla e
  rl d
  ld hl,1800
  or a
  sbc hl,de
  ld (ay+4),hl
  ld hl,fcnt2           ; ronronar
  inc (hl)
  ld a,(hl)
  and 1
  add a,8
  ld (ay+10),a
.fx:
  ld a,(playing)        ; choque: por cima de tudo no canal C
  dec a
  jr nz,.nofx
  ld a,(sfx)
  or a
  jr z,.nofx
  or 7
  ld (ay+6),a
  ld hl,900
  ld (ay+4),hl
  ld a,14
  ld (ay+10),a
  ld hl,ay+7
  res 5,(hl)
.nofx:
  ld a,(playing)
  dec a
  jr nz,.nobip
  ld hl,bipt
  ld a,(hl)
  or a
  jr z,.nobip
  dec (hl)
  ld hl,105             ; ~1050 Hz
  ld (ay+4),hl
  ld a,13
  ld (ay+10),a
.nobip:
  pop ix
.send:
  ld hl,ay
  ld e,0
.out:
  ld bc,$FFFD
  out (c),e
  ld b,$BF
  ld a,(hl)
  out (c),a
  inc hl
  inc e
  ld a,e
  cp 11
  jr nz,.out
  ret
calada:                 ; Z = sem musica
  ld a,(playing)
  cp 3
  ret z
  cp 5
  ret z
  cp 2
  ret nz
  ld a,(won)
  dec a
  ret
menos:
  di
  ld hl,(score)
  or a
  sbc hl,de
  jr nc,.z
  ld hl,0
.z:
  ld (score),hl
  ei
  ret
play:                   ; hl = sequencia
  di
  ld (jptr),hl
  xor a
  ld (jcnt),a
  ei
  ret
; duracao (1/50 s), nota A, nota B, nota C ... 0
seqgo:  db 8,45,0,0, 42,0,0,0, 8,45,0,0, 42,0,0,0, 32,57,45,0, 0
seqwin: db 7,40,33,21, 7,40,33,21, 7,40,33,21, 20,45,37,21, 9,42,38,14, 20,47,44,16, 9,44,40,16, 50,49,45,21, 6,0,0,0, 0
jptr:   dw 0
jcnt:   db 0
jlen:   db 0
jon:    ds 4
period:                 ; a=nota -> hl
  add a,a
  ld l,a
  ld h,0
  ld de,pertab
  add hl,de
  ld a,(hl)
  inc hl
  ld h,(hl)
  ld l,a
  ret

; ---------------------------------------------------------------- leitor de musica (formato descrito em musica.py)
tune:
  ld bc,$7FFD
  ld a,$17
  out (c),a
  ld hl,mrst
  ld a,(hl)
  or a
  jr z,.synth
  ld (hl),0
  ld hl,mch             ; tudo a zero
  ld de,mch+1
  ld bc,MCL*3-1
  ld (hl),0
  ldir
  ld a,(mcur)
  add a,a
  ld e,a
  ld d,0
  ld hl,mtab
  add hl,de
  ld a,(hl)
  inc hl
  ld h,(hl)
  ld l,a
  ld e,(hl)
  inc hl
  ld d,(hl)
  inc hl
  ld (mins),de
  ld a,(hl)
  inc hl
  ld (mnl),a
  ld ix,mch
  ld b,3
.ini:
  ld e,(hl)
  inc hl
  ld d,(hl)
  inc hl
  ld a,(hl)
  inc hl
  ld (ix+8),a
  ld a,(hl)
  inc hl
  ld (ix+9),a
  ld (ix+0),e
  ld (ix+1),d
  ld de,MCL
  add ix,de
  djnz .ini
.synth:
  ld ix,mch
  ld c,0
.ch:
  push bc
  ld a,(ix+2)
  or a
  call z,parse
  pop bc
  push bc
  call voice            ; -> de=periodo b=volume
  ld a,b
  pop bc
  ld b,0
  ld hl,ay+8
  add hl,bc
  ld (hl),a
  ld hl,ay
  add hl,bc
  add hl,bc
  ld (hl),e
  inc hl
  ld (hl),d
  ld de,MCL
  add ix,de
  inc c
  ld a,c
  cp 3
  jr nz,.ch
  ld a,(cbank)          ; repoe o banco do jogo
  or $10
  ld bc,$7FFD
  out (c),a
  ret

parse:
  ld l,(ix+0)
  ld h,(ix+1)
.p:
  ld a,(hl)
  inc hl
  cp $80
  jp c,.note
  cp $C0
  jr nc,.dur
  sub $A0
  jr c,.ins
  jr z,.volta
  dec a
  jr z,.fimp
  dec a
  jr z,.pad
  dec a
  ld a,(hl)
  inc hl
  jr nz,.ins2
  ld (ix+3),a           ; A3: duracao longa
  jr .p
.dur:
  sub $BF
  ld (ix+3),a
  jr .p
.volta:
  ld l,(ix+8)
  ld h,(ix+9)
  jr .p
.fimp:
  ld (ix+5),a
  ld l,(ix+6)
  ld h,(ix+7)
  jr .p
.pad:
  ld e,(hl)
  inc hl
  ld d,(hl)
  inc hl
  ld a,(hl)
  inc hl
  ld (ix+5),a
  ld (ix+6),l
  ld (ix+7),h
  ex de,hl
  jr .p
.ins:
  add a,$20             ; 80..9F -> 0..1F
.ins2:
  push hl
  ld c,a
  ld a,(mnl)
  ld b,a
  ld a,c
  sub b
  jr c,.longo
  add a,a               ; curto: so' os passos (2 bytes)
  ld c,a
  ld a,b
  add a,a
  add a,a
  add a,a
  add a,c
  call .end
  xor a
  ld (ix+17),a
  ld (ix+18),a
  ld (ix+20),a
  dec a
  ld (ix+21),a
  pop hl
  jr .p
.longo:
  ld a,c
  add a,a
  add a,a
  add a,a
  call .end
  ld a,(hl)
  ld (ix+16),a
  inc hl
  ld a,(hl)
  ld (ix+17),a
  inc hl
  ld a,(hl)
  ld (ix+18),a
  inc hl
  ld a,(hl)
  ld (ix+28),a
  inc hl
  ld a,(hl)
  ld (ix+20),a
  inc hl
  ld a,(hl)
  ld (ix+21),a
  pop hl
  jp .p
.end:                   ; a=desvio do instrumento: guarda o inicio dos passos
  ld e,a
  ld d,0
  ld hl,(mins)
  add hl,de
  ld a,(hl)
  ld (ix+12),a
  inc hl
  ld a,(hl)
  ld (ix+13),a
  inc hl
  ret
.note:
  ld (ix+0),l
  ld (ix+1),h
  or a
  jr z,.rest
  add a,(ix+5)
.rest:
  ld (ix+4),a
  ld c,a
  ld a,(ix+3)
  ld (ix+2),a
  ld a,c
  or a
  ret z
  xor a
  ld (ix+22),a
  ld (ix+23),a
  ld a,(ix+12)
  ld (ix+10),a
  ld a,(ix+13)
  ld (ix+11),a
  ld a,(ix+16)
  ld (ix+14),a
  ld a,(ix+17)
  ld (ix+15),a
  ld a,(ix+24)          ; nota anterior, para o deslize
  ld (ix+26),a
  ld a,(ix+25)
  ld (ix+27),a
  ld a,c
  call period
  ld (ix+24),l
  ld (ix+25),h
  ld a,(ix+18)
  or a
  ret z
  ex de,hl              ; amplitude do vibrato = periodo*K/16384, pelo menos 1
  ld hl,0
  ld a,(ix+28)
  ld bc,$0800
.m:
  add hl,hl
  rl c
  add a,a
  jr nc,.m0
  add hl,de
  jr nc,.m0
  inc c
.m0: djnz .m
  sla c
  sla c
  ld a,h
  rlca
  rlca
  and 3
  or c
  jr nz,.m1
  inc a
.m1: ld (ix+19),a
  ret

voice:                  ; c=canal -> de=periodo b=volume
  ld b,0
  ld de,1
  dec (ix+2)
  ld a,(ix+4)
  or a
  ret z
  ld l,(ix+10)
  ld h,(ix+11)
  ld a,(hl)
  cp $90
  jr nz,.st
  ld l,(ix+12)          ; volta ao primeiro passo
  ld h,(ix+13)
  ld (ix+10),l
  ld (ix+11),h
  ld a,(hl)
.st:
  inc hl
  ld b,a
  bit 6,b
  jr z,.nn
  ld e,(hl)             ; ruido
  inc hl
  ld a,c
  cp 2
  jr nz,.nc
  ld a,(playing)        ; na corrida o canal C e' do motor: os pratos passam para o B
  dec a
  jr nz,.nc
  ld a,(ay+7)
  bit 4,a
  jr z,.nn
  and $EF
  jr .nm
.nc:
  push bc
  ld b,c
  inc b
  ld a,4
.nb: add a,a
  djnz .nb
  cpl
  ld c,a
  ld a,(ay+7)
  and c
  pop bc
.nm:
  ld (ay+7),a
  ld a,e
  ld (ay+6),a
.nn:
  ld de,0
  bit 5,b
  jr z,.np
  ld e,(hl)             ; periodo proprio (bateria)
  inc hl
  ld d,(hl)
  inc hl
.np:
  bit 7,b
  jr nz,.fica
  bit 4,b
  jr z,.segue
  inc (ix+23)
  ld a,(ix+23)
  cp (hl)
  inc hl
  jr nz,.fica
  ld (ix+23),0
.segue:
  ld (ix+10),l
  ld (ix+11),h
.fica:
  ld a,b
  and 15
  ld b,a
  ld a,(ix+2)           ; ultima imagem da nota
  or a
  jr nz,.nr
  ld a,(ix+21)
  inc a
  jr z,.nr
  dec a
  ld b,a
.nr:
  push de
  ld l,(ix+24)
  ld h,(ix+25)
  ld a,(ix+17)
  or a
  jr z,.na
  ld d,a                ; arpejo
  ld e,(ix+14)
  ld d,(ix+15)
  ld a,(de)
  cp $80
  jr nz,.a1
  ld e,(ix+16)
  ld d,(ix+17)
  ld a,(de)
.a1:
  inc de
  ld (ix+14),e
  ld (ix+15),d
  bit 6,a
  jr z,.a2
  or $80
.a2:
  add a,(ix+4)
  call period
.na:
  ld a,(ix+22)
  bit 1,(ix+20)
  jr z,.nd
  cp 3
  jr nc,.nd
  push bc               ; deslize: periodo += (anterior-base)*(3-i)/5, arredondado para baixo
  push hl
  ld c,a
  ld a,3
  sub c
  ld b,a
  ex de,hl
  ld l,(ix+26)
  ld h,(ix+27)
  or a
  sbc hl,de
  ld c,0
  jr nc,.d1
  inc c
  ex de,hl
  ld hl,0
  or a
  sbc hl,de
.d1:
  ex de,hl
  ld hl,0
  bit 0,c
  jr z,.d2
  ld l,4
.d2: add hl,de
  djnz .d2
  ld de,5
  ld b,d                ; bc = quociente; o sinal vai para a
  ld a,c
  ld c,d
.d3: or a
  sbc hl,de
  jr c,.d4
  inc bc
  jr .d3
.d4:
  pop hl
  rra
  jr c,.d5
  add hl,bc
  jr .d6
.d5: or a
  sbc hl,bc
.d6:
  pop bc
.nd:
  ld a,(ix+18)          ; vibrato
  or a
  jr z,.nv
  cp (ix+22)
  jr nc,.nv
  ld a,(ix+22)
  ld de,vib8
  bit 0,(ix+20)
  jr z,.v8
  ld de,vib6
.v6: sub 6
  jr nc,.v6
  add a,6
.v8:
  and 7
  add a,e
  ld e,a
  jr nc,.v1
  inc d
.v1:
  ld a,(de)
  or a
  jr z,.nv
  ld e,(ix+19)
  ld d,0
  add a,a
  jr c,.vm
  add hl,de             ; +1 ou +2
  cp 4
  jr nz,.nv
  add hl,de
  jr .nv
.vm:
  or a
  sbc hl,de
  cp -2
  jr z,.nv
  or a
  sbc hl,de
.nv:
  inc (ix+22)
  pop de
  ld a,d
  or e
  ret nz                ; a bateria manda no periodo
  ex de,hl
  ret
MCL   equ 29
msel: db 1              ; som da corrida: 0 motor, 1 musica
mrst: db 1

setbank0: xor a
setbank:
  ld (cbank),a
  or $10
  push bc
  ld bc,$7FFD
  out (c),a
  pop bc
  ret

; ---------------------------------------------------------------- 1 imagem
frame:
  call getkeys
  call logic
  call buildview
  call gantry
  call sprites
.wl:
  ld a,(fcnt)
  cp 2
  jr c,.wl
.go:
  ld a,(fcnt)
  ld (lastf),a
  xor a
  ld (fcnt),a
  call drawcells
  call drawpano
  jp hud

; ---------------------------------------------------------------- teclas
; bit0 esq bit1 dir bit2 acel bit3 travao bit4 espaco/0
getkeys:                ; keys: bit0 esq 1 dir 2 acelerar 3 travar 4 comecar
  ld e,0
  ld a,(ctl)
  or a
  jr z,.kb
  dec a
  jr z,.kemp
  ld bc,$EFFE           ; Sinclair 1: 6 7 8 9 0
  in a,(c)
  cpl
  ld c,a
  bit 4,c
  jr z,.s1
  set 0,e
.s1: bit 3,c
  jr z,.s2
  set 1,e
.s2: ld a,c
  and 3                 ; 9 (cima) ou 0 (fogo)
  jr z,.s3
  set 2,e
.s3: bit 2,c
  jr z,.st
  set 3,e
  jr .st
.kemp:
  ld bc,31
  in a,(c)
  ld c,a
  and 3
  cp 3                  ; esquerda e direita juntas: nao ha interface
  jr z,.st
  bit 1,c
  jr z,.k1
  set 0,e
.k1: bit 0,c
  jr z,.k2
  set 1,e
.k2: ld a,c
  and $18
  jr z,.k3
  set 2,e
.k3: bit 2,c
  jr z,.k4
  set 3,e
.k4: bit 4,c
  jr z,.st
  set 4,e
  jr .st
.kb:
  ld hl,keymap
  ld d,1
.kl:
  ld a,(hl)
  call keydn
  jr nc,.kn
  ld a,e
  or d
  ld e,a
.kn: inc hl
  sla d
  bit 4,d
  jr z,.kl
.st:
  ld a,20               ; 0
  call keydn
  jr c,.go
  ld a,30               ; ENTER
  call keydn
  jr nc,.j
.go: set 4,e
.j: ld a,e
  ld (keys),a
  ld b,$7F              ; M liga/desliga a musica
  in a,(c)
  and 4
  ld hl,mkey
  ld b,(hl)
  ld (hl),a
  ret nz
  cp b
  ret z
  ld a,(mute)
  xor 1
  ld (mute),a
  ret

keydn:                  ; a=indice -> carry se premida
  push de
  ld b,$FE
.r: sub 5
  jr c,.o
  rlc b
  jr .r
.o: add a,6
  ld c,$FE
  in d,(c)
.s: rr d
  dec a
  jr nz,.s
  ccf
  pop de
  ret
keymap: db 26,25,10,5   ; O P Q A

; ---------------------------------------------------------------- logica
logic:
  ld hl,tick
  inc (hl)
  ld a,(playing)
  or a
  jr z,.demo
  dec a
  jr nz,.over
  ; acelerar / travar
  ld hl,(spd)
  ld a,(keys)
  bit 3,a
  jr nz,.brake
  bit 2,a
  jr nz,.acc
  ld de,-5
  jr .ds
.brake: ld de,-20
  jr .ds
.acc:
  ld de,0               ; logo a seguir a um choque o motor nao responde
  ld a,(sfx)
  or a
  jr nz,.ds
  ld e,6
  ld a,h
  cp 2
  jr c,.ds
  ld e,3
.ds: add hl,de
  jr .clamp
.over:
  ld hl,(spd)
  ld de,-10
  add hl,de
  jr .clamp
.demo:
  ld hl,480
.clamp:
  bit 7,h
  jr z,.c1
  ld hl,0
.c1:
  ex de,hl
  ld a,(pitch)
  add a,a
  ld l,a
  ld h,0
  ld bc,maxsp
  add hl,bc
  ld a,(hl)
  inc hl
  ld h,(hl)
  ld l,a                ; maximo nesta inclinacao
  or a
  sbc hl,de
  ex de,hl
  jr nc,.c2
  ld de,-8
  add hl,de
.c2:
  ; fora de estrada
  ld a,(px+1)
  or a
  jp p,.ab
  neg
.ab: cp 84
  jr c,.on
  ld a,h
  or a
  jr z,.on
  ld de,-40
  add hl,de
.on:
  ld (spd),hl
  ld a,(sfx)
  or a
  jr z,.ns
  dec a
  ld (sfx),a
.ns:
  ; direcao
  ld a,(playing)
  or a
  jp z,.nosteer
  ld hl,(spd)
  ld d,h
  ld e,l
  add hl,hl
  add hl,de             ; volante = 3 x velocidade, ate 4 pontos
  ld a,h
  cp 4
  jr c,.s1
  ld hl,1024
.s1: ex de,hl           ; de = passo lateral
  ld hl,(px)
  ld a,(playing)
  dec a
  jr nz,.s3
  ld a,(keys)
  bit 0,a
  jr z,.s2
  or a
  sbc hl,de
.s2:
  ld a,(keys)
  bit 1,a
  jr z,.s3
  add hl,de
.s3:
  ; forca para fora: velocidade/16 * tabela[nivel][curva]
  push hl
  push bc
  ld a,(level)
  ld e,a
  add a,a
  add a,a
  add a,e
  ld e,a
  ld a,(curve)
  or a
  jp p,.cp
  neg
.cp: add a,e
  ld e,a
  ld d,0
  ld hl,pushtab
  add hl,de
  ld a,(playing)
  dec a
  ld a,(hl)
  jr z,.cq
  xor a                 ; fora da corrida nao empurra
.cq: ld hl,(spd)
  srl h
  rr l
  srl h
  rr l
  srl h
  rr l
  srl h
  rr l
  ex de,hl
  ld hl,0
  or a
  jr z,.cz
  ld b,a
.cm: add hl,de
  djnz .cm
.cz: ex de,hl
  pop bc
  pop hl
  ld a,(curve)
  or a
  jp m,.cn
  or a
  sbc hl,de
  jr .cd
.cn: add hl,de
.cd:
  ld a,h                ; limites +-98
  or a
  jp m,.neg
  cp 87
  jr c,.pok
  ld hl,86*256
  jr .hitb
.neg: cp -87
  jr nc,.pok
  ld hl,-86*256
.hitb:
  ld (px),hl
  ld a,(playing)
  dec a
  jr nz,.nosteer
  ld hl,(spd)
  ld a,h
  cp 1
  jr c,.nosteer         ; devagar nao conta
  ld hl,64
  ld (spd),hl
  ld a,18
  ld (sfx),a
  jr .nosteer
.pok: ld (px),hl
.nosteer:
  ; avanco
  ld hl,(spd)
  ld a,(phfrac)
  add a,l
  ld (phfrac),a
  ld a,h
  adc a,0
  ld c,a                ; fases avancadas
  ld b,0
  ld hl,fase8
  add a,(hl)
  and 7
  ld (hl),a
  ld a,(playing)
  dec a
  jp nz,.nochk
  ld hl,(dleft)
  or a
  sbc hl,bc
  ld (dleft),hl
  jr z,.meta
  jr nc,.nometa
.meta: ld a,1
  ld (won),a
.nometa:
  ld a,(pacc)           ; barra de progresso
  add a,c
  ld hl,pstep
  cp (hl)
  jr c,.nb
  sub (hl)
  ld (pacc),a
  ld hl,bar
  ld a,(hl)
  cp 240
  jp nc,.nochk
  inc (hl)
  ld e,a
  and 7
  ld d,a
  ld a,$80
  jr z,.b0
.bs: rrca
  dec d
  jr nz,.bs
.b0: ld d,a
  ld a,e
  rrca
  rrca
  rrca
  and 31
  add a,$E1
  ld l,a
  ld h,$51
  ld b,5
.bp: ld a,(hl)
  or d
  ld (hl),a
  inc h
  djnz .bp
  ld b,0
  jr .nochk
.nb: ld (pacc),a
.nochk:
  ; pista
  ld hl,(dleft)
  ld de,210
  or a
  sbc hl,de
  jr nc,.nost
  xor a
  ld (ctarget),a
  ld a,2
  ld (ptarget),a
.nost:
  push bc
  call warning
  pop bc
  ld hl,(seglen)
  or a
  sbc hl,bc
  ld (seglen),hl
  jp nc,.seg
  ld hl,(trkp)
  ld a,(hl)
  or a
  jr nz,.sg
  ld hl,(trk0)
.sg:
  ld a,(hl)
  push af
  inc hl
  ld e,(hl)
  inc hl
  ld a,(hl)
  ld (ptarget),a
  inc hl
  ld (trkp),hl
  pop af
  ld l,a
  ld h,0
  add hl,hl
  add hl,hl
  add hl,hl
  ld (seglen),hl
  ld a,e
  ld (ctarget),a
.seg:
  ld a,c
  or a
  jr z,.nocurve
  ld hl,ctime
  dec (hl)
  jr nz,.nocurve
  ld (hl),4
  ld a,(ctarget)
  ld hl,curve
  ld b,(hl)
  sub b
  jr z,.nocurve
  jp m,.cdn
  inc b
  jr .cck
.cdn: dec b
.cck:                   ; a inclinacao limita a curva
  ld a,(pitch)
  ld e,a
  ld d,0
  ld hl,maxk
  add hl,de
  ld a,b
  or a
  jp p,.cca
  neg
.cca: ld d,a
  ld a,(hl)
  cp d
  jr c,.nocurve
  ld a,b
  ld (curve),a
.nocurve:
  ld a,c
  or a
  jr z,.nopitch
  ld hl,ptime
  dec (hl)
  jr nz,.nopitch
  ld (hl),5
  ld a,(pitch)
  ld b,a
  ld a,(ptarget)
  sub b
  jr z,.nopitch
  jp m,.pdn
  inc b
  jr .pck
.pdn: dec b
.pck:
  ld e,b
  ld d,0
  ld hl,maxk
  add hl,de
  ld a,(curve)
  or a
  jp p,.pca
  neg
.pca: ld d,a
  ld a,(hl)
  cp d
  jr c,.nopitch
  ld a,b
  ld (pitch),a
.nopitch:
  ; horizonte: panof += curva*spd/8
  ld a,(curve)
  or a
  jr z,.nopan
  ld hl,(spd)
  ld d,0
  ld b,3
.pd: srl h
  rr l
  djnz .pd
  ex de,hl
  ld hl,0
  bit 7,a
  jr z,.pp
  neg
.pp: ld b,a
.pm: add hl,de
  djnz .pm
  ex de,hl
  ld hl,(panof)
  ld a,(curve)
  or a
  jp m,.pl
  add hl,de
  jr .ps
.pl: or a
  sbc hl,de
.ps: ld (panof),hl
.nopan:
  ; rivais
  ld ix,riv
  ld b,3
.rl:
  push bc
  ld a,b
  ld (rix),a
  ld hl,(spd)
  ld e,(ix+2)
  ld d,(ix+3)
  or a
  sbc hl,de
  ld d,h
  ld e,l
  sra h
  rr l
  add hl,de             ; 1.5 * vel. relativa
  ex de,hl
  ld l,(ix+0)
  ld h,(ix+1)
  or a
  sbc hl,de
  ld a,h
  cp 200
  jr nc,.passed
  cp 60
  jr c,.near
  ld hl,60*256
.near:
  ld a,h
  cp 5
  jp nc,.sz
.passed:
  call rndlane
  ld (ix+4),a
  ld a,(dif)            ; em quantos de 8 muda de faixa
  add a,a
  add a,a
  ld hl,level
  add a,(hl)
  ld e,a
  ld d,0
  ld hl,swprob
  add hl,de
  ld c,(hl)
  call rnd
  and 7
  cp c
  ld a,(ix+4)
  jr nc,.same
  ld a,(dif)
  or a
  jr z,.any             ; no facil ninguem tapa o caminho
  ld a,(level)
  cp 2
  jr c,.any
  ld a,(tick)           ; neve e noite: metade tapa a faixa do jogador
  rra
  jr c,.any
  ld a,(px+1)
  add a,30
  jp m,.lf
  cp 61
  ld a,0
  jr c,.same
  ld a,61
  jr .same
.lf: ld a,-61
  jr .same
.any: call rndlane
.same:
  call tgtptr
  ld (hl),a
  ld c,a                ; amarelo = vai mudar de faixa (bit 3: ainda por mudar)
  ld a,(ix+2)
  and $F0
  ld b,a
  ld a,c
  cp (ix+4)
  ld a,b
  jr z,.fica
  or $0E
  jr .pinta
.fica: or 5
  ld hl,rix
  bit 0,(hl)
  jr z,.pinta
  or 7
.pinta: ld (ix+2),a
  ld hl,60*256
.sz: ld (ix+0),l
  ld (ix+1),h
  ld a,h
  cp 46
  jr nc,.stay
  push hl
  call tgtptr
  ld a,(hl)
  ld c,a
  sub (ix+4)
  jr z,.done
  jp m,.gol
  cp 4
  jr c,.snap
  ld a,(ix+4)
  add a,4
  jr .setl
.gol: cp -3
  jr nc,.snap
  ld a,(ix+4)
  sub 4
  jr .setl
.snap: res 3,(ix+2)
  ld a,c
.setl: ld (ix+4),a
.done: pop hl
.stay:
  ; choque
  ld a,(playing)
  dec a
  jr nz,.nohit
  ld a,h
  cp 7
  jp nc,.nohit
  ld c,(ix+4)
  ld a,(px+1)
  sub c
  jp p,.hp
  neg
.hp: cp 36
  jr nc,.nohit
  ld (ix+1),11
  ld hl,(spd)
  srl h
  rr l
  srl h
  rr l
  srl h
  rr l
  ld (spd),hl
  ld a,18
  ld (sfx),a
  call choque
.nohit:
  ld de,5
  add ix,de
  pop bc
  dec b
  jp nz,.rl
  ret

warning:                ; linha 1: setas antes das curvas 3 e 4
  ld a,(playing)
  dec a
  ret nz
  ld hl,(ctarget)
  ld a,l
  ld hl,curve
  sub (hl)
  jp nz,.keep           ; ainda a entrar na curva: deixa o aviso
  ld hl,(dleft)
  ld de,290
  or a
  sbc hl,de
  jr c,.none
  ld hl,(seglen)
  ld a,h
  or a
  jr nz,.none
  ld a,l
  cp 72
  jr nc,.none
  ld hl,(trkp)          ; espreita o proximo troco
  ld a,(hl)
  or a
  jr nz,.p
  ld hl,(trk0)
.p: inc hl
  ld a,(hl)
  ld b,a
  or a
  jp p,.ab
  neg
.ab: cp 3
  jr c,.none
  ld a,b
  jr .set
.none: xor a
.set:
  ld hl,warn
  cp (hl)
  ret z
  ld (hl),a
  push af
  call .off             ; limpa os dois lados
  pop af
  or a
  ret z
  jp m,.lft
  push af
  ld hl,wR
  ld de,$4013
  jr .big
.lft:
  neg
  push af
  ld hl,wL
  ld de,$4009
.big:
  push de
  call bigprint
  pop de
  pop af
  cp 4
  ld a,$46              ; amarelo: curva 3
  jr nz,.col
  ld a,$C2              ; vermelho a piscar: curva 4
.col:
  ld h,$58
  ld l,e
  call hud.four
  ld c,a
  ld a,l
  add a,28
  ld l,a
  ld a,c
  jp hud.four
.off:
  ld hl,$5809           ; tira o piscar
  call .na
  ld hl,$5813
  call .na
  ld hl,$5829
  call .na
  ld hl,$5833
  call .na
  ld hl,wN
  ld de,$4009
  call bigprint
  ld hl,wN
  ld de,$4013
  jp bigprint
.na: ld a,$46
  jp hud.four
.keep:
  ret
wR: db ">>",0
wL: db "<<",0
wN: db "  ",0
; quanto a curva empurra (a 640: volante todo = 26; acima disso e' preciso travar)
pushtab:
  db 0,4,10,18,27
  db 0,5,13,24,34
  db 0,6,14,27,36
  db 0,6,15,29,38

; ---------------------------------------------------------------- portico da meta
; escreve blocos fixos no mapa CUR; os carros sao desenhados por cima
GA equ 223
GB equ 203
GC equ 135
gantry:
  xor a
  ld (gm),a
  ld a,(playing)
  dec a
  ret nz
  ld hl,(dleft)
  ld a,h
  or a
  ret nz
  ld a,l
  srl a
  cp 56
  ret nc
  ld e,a
  ld d,0
  ld hl,ztY             ; chao a essa distancia
  ld a,(pitch)
  or a
  jr z,.y0
  ld b,a
  push de
  ld de,56
.yk: add hl,de
  djnz .yk
  pop de
.y0: add hl,de
  ld a,(hl)
  cp 255
  ret z
  ld (gy),a
  ld hl,ztC             ; desvio da curva que ainda restar
  ld a,(acurve)
  or a
  jr z,.k0
  ld b,a
  push de
  ld de,56
.k: add hl,de
  djnz .k
  pop de
.k0: add hl,de
  ld a,(hl)
  ld c,a
  ld a,(curve)
  or a
  ld a,c
  jp p,.kp
  neg
.kp: ld (gcx),a
  ld hl,gantab
  add hl,de
  add hl,de
  add hl,de
  add hl,de
  ld a,(hl)
  ld (ghw),a
  inc hl
  ld a,(gy)             ; topo e fundo da faixa, em meios blocos
  sub (hl)
  jr nc,.t
  xor a
.t: srl a
  srl a
  ld (gt),a
  inc hl
  ld a,(gy)
  sub (hl)
  jr nc,.b
  xor a
.b: srl a
  srl a
  ld b,a
  ld a,(gt)
  cp b
  jr c,.b1
  ld b,a                ; pelo menos meio bloco
  inc b
.b1: ld a,b
  ld (gb),a
  inc hl
  ld a,(hl)
  ld (gth),a
  ; colunas esquerda e direita
  ld a,(ghw)
  ld b,a
  call .edges
  ; faixa
  ld a,(gt)
  ld d,a
  ld a,(gb)
  ld e,a
  call .bandr
  ld a,(gt)
  srl a
  ld c,a
.pr:
  ld a,(gl)
  call .post
  ld a,(gr)
  call .post
  inc c
  ld a,(gy)
  srl a
  srl a
  srl a
  cp c
  jr nc,.pr
  ; linha no asfalto
  ld a,(gth)
  or a
  ret z
  ld a,(ghw)            ; largura da estrada = 5/6 do portico
  ld b,a
  srl a
  srl a
  ld c,a
  ld a,b
  sub c
  ld b,a
  call .edges
  ld a,(gy)
  srl a
  srl a
  cp 23
  jr c,.g1
  ld a,23
.g1: ld e,a
  inc e
  ld a,(gth)
  ld d,a
  ld a,e
  sub d
  ld d,a
; pinta meios blocos d..e-1 entre as colunas gl e gr
.bandr:
  ld a,d
  srl a
  ld c,a                ; linha
  ld b,0                ; que metades cobre: 0 cheio, 1 cima, 2 baixo
  bit 0,d
  jr z,.ev
  ld b,2
  inc d
  jr .go
.ev:
  inc d
  ld a,d
  cp e
  jr c,.full
  ld b,1
  jr .go
.full: inc d
.go:
  push de
  ld a,(gl)
.cx:
  push af
  ld e,a
  call .cell
  jr c,.sk
  add a,b
  ld (hl),a
.sk:
  pop af
  inc a
  ld hl,gr
  cp (hl)
  jp m,.cx
  jr z,.cx
  pop de
  ld a,d
  cp e
  jr c,.bandr
  ret
.post:                  ; a=coluna c=linha
  call .cell
  ret c
  add a,3
  ld (hl),a
  ret
.cell:                  ; a=coluna c=linha -> hl=celula, a=primeiro bloco do grupo, carry se fora
  cp 32
  ccf
  ret c
  ld l,a
  ld a,c
  cp 12
  ccf
  ret c
  push de
  ld d,l
  ld l,a
  ld h,0
  add hl,hl
  add hl,hl
  add hl,hl
  add hl,hl
  add hl,hl
  ld e,d
  ld d,high CUR
  add hl,de
  pop de
  ld a,c
  cp 4
  ld a,GA
  jr c,.cr
  ld a,c
  cp 8
  ld a,GB
  jr c,.cr
  ld a,GC
.cr: or a
  ret
.edges:                 ; b=meia largura -> gl, gr (colunas, com sinal)
  ld a,(gcx)
  ld l,a
  rla
  sbc a,a
  ld h,a
  ld de,128
  add hl,de
  push hl
  ld e,b
  ld d,0
  or a
  sbc hl,de
  call .d8
  ld (gl),a
  pop hl
  add hl,de
  call .d8
  ld (gr),a
  ret
.d8:
  sra h
  rr l
  sra h
  rr l
  sra h
  rr l
  ld a,l
  ret
gm:  db 0
gy:  db 0
gcx: db 0
ghw: db 0
gt:  db 0
gb:  db 0
gth: db 0
gl:  db 0
gr:  db 0

rndlane:                ; a = -61, 0 ou 61
  call rnd
  and 3
  cp 3
  jr nz,.k
  xor a
.k: dec a
  ret z
  ld a,61
  ret p
  ld a,-61
  ret
tgtptr:                 ; hl = faixa de destino deste adversario (guarda a)
  ld hl,rtgt-1
  push de
  ld de,(rix)
  ld d,0
  add hl,de
  pop de
  ret
rnd:
  ld a,(seed)
  ld e,a
  add a,a
  add a,a
  add a,e
  add a,17
  ld (seed),a
  ld e,a
  ld a,r
  xor e
  rrca
  rrca
  rrca
  ret

; ---------------------------------------------------------------- vista
buildview:
  ld a,(curve)
  or a
  ld c,0
  jp p,.pos
  neg
  inc c
.pos:
  ld (acurve),a
  ld b,a
  ld a,(mirror)
  cp c
  jr z,.same
  ld a,c
  ld (mirror),a
  push bc
  call invalidate
  pop bc
.same:
  ld a,(pitch)          ; conjunto de blocos: 0 descida, 1 plano, 2 subida
  ld c,0
  cp 2
  jr c,.g
  ld c,1
  jr z,.g
  inc c
.g: ld a,(group)
  cp c
  jr z,.gs
  ld a,c
  ld (group),a
  push bc
  ld hl,SHOWN
  ld de,SHOWN+1
  ld bc,255
  ld (hl),b
  ld (hl),255
  ldir
  pop bc
.gs:
  ld a,(pitch)
  ld e,a
  add a,a
  add a,a
  add a,e
  add a,b
  ld e,a
  ld d,0
  ld hl,viewbk
  add hl,de
  ld a,(hl)
  call setbank
  ld hl,viewr
  add hl,de
  ld a,(hl)
  ld hl,fase8
  add a,(hl)
  ld h,a
  ld l,0
  ld de,$C000
  add hl,de
  ld de,CUR
  ld b,8
  call copyrows
  ld a,6                ; linhas de baixo: iguais em todas as inclinacoes
  call setbank
  ld a,(acurve)
  add a,a
  add a,a
  add a,a
  ld hl,fase8
  add a,(hl)
  ld h,a
  ld l,0
  srl h
  rr l
  ld de,$E000
  add hl,de
  ld de,CUR+256
  ld b,4
  call copyrows
.pages:
  ld a,(group)
  ld b,a
  add a,a
  add a,a
  add a,a
  add a,b
  add a,high TA
  ld b,a
  add a,8
  ld (apt),a
  ld (apt+1),a
  ld a,(mirror)
  or a
  ld a,b
  ld c,high TC
  jr z,.pg
  add a,27
  ld c,(high TC)+9
.pg: ld (tpage),a
  ld (tpage+1),a
  ld a,c
  ld (tpage+2),a
  ld hl,poolA
  ld a,(tick)
  rra
  jr nc,.pa
  ld hl,poolB
.pa: ld de,pool
  ld bc,6
  ldir
  ret
poolA: db 231,207,195, 243,231,225
poolB: db 243,231,225, 255,255,255
; quatro tabelas seguidas, por grupo de 4 linhas
tpage:  ds 3
apt:    db 0,0,(high TC)+8
tbank:  db 0,4,4
dynbase: db 231,207,PC1

copyrows:               ; hl=mapa de=destino b=linhas
  ld a,(mirror)
  or a
  ld a,b
  jr nz,.mir
.f1:
  dup 32
  ldi
  edup
  dec a
  jp nz,.f1
  ret
.mir:
  ex de,hl
  ld a,31
  add a,e
  ld e,a
.m1:
  dup 32
  ld a,(de)
  dec de
  ld (hl),a
  inc hl
  edup
  ld a,e
  add a,64
  ld e,a
  jr nc,.m2
  inc d
.m2: dec b
  jp nz,.m1
  ret

invalidate:
  ld hl,SHOWN
  ld de,SHOWN+1
  ld bc,383
  ld (hl),255
  ldir
  ret

; ---------------------------------------------------------------- sprites
sprites:
  ; ordenar 3 rivais, do mais longe para o mais perto
  ld hl,riv
  ld de,riv+5
  ld bc,riv+10
  ld (ord),hl
  ld (ord+2),de
  ld (ord+4),bc
  ld ix,ord
  call cmpsw
  ld ix,ord+2
  call cmpsw
  ld ix,ord
  call cmpsw
  ld hl,(ord)
  call drawriv
  ld hl,(ord+2)
  call drawriv
  ld hl,(ord+4)
  call drawriv
  ; jogador
  ld a,(px+1)
  ld l,a
  rla
  sbc a,a
  ld h,a
  ld de,128-24
  add hl,de
  ld a,(sfx)            ; derrapagem no choque
  and 3
  add a,a
  add a,a
  ld e,a
  ld d,0
  add hl,de
  ld a,l
  and $FE
  ld l,a
  push hl
  ; posicao da cabina
  ld a,(playing)
  dec a
  jr nz,.nl
  ld a,(keys)
  rra
  jr nc,.nl1
  dec hl
  dec hl
.nl1: rra
  jr nc,.nl
  inc hl
  inc hl
.nl: ex de,hl           ; de=cabina
  pop hl                ; hl=carrocaria
  ld a,(mirror)
  inc a
  ld b,a
  call fxsoon           ; com efeitos por cima, o carro leva sempre blocos novos
  ld a,(pkey)
  cp l
  jr nz,.new
  ld a,(pkey+1)
  cp e
  jr nz,.new
  ld a,(pkey+2)
  cp b
  ld a,0
  jr z,.old
.new:
  ld a,l
  ld (pkey),a
  ld a,e
  ld (pkey+1),a
  ld a,b
  ld (pkey+2),a
  ld a,(pbase)
  xor PC1^PC2
  ld (pbase),a
  ld a,1
.old: ld (pfresh),a
  ld a,1
  ld (isply),a
  push de
  ld (sx),hl
  ld (bsx),hl
  ld a,PL_COLS
  ld (scols),a
  ld hl,PL_COLS*PL_H*2
  ld (sstr),hl
  ld a,4
  ld (sshf),a
  ld a,PL_H*2
  ld (scst),a
  xor a
  ld (sattr),a
  ld hl,player+16
  ld (sdata),hl
  ld a,72
  ld (sy),a
  ld a,PL_H-8
  ld (sh),a
  call blit
  pop hl
  ld (sx),hl
  ld hl,player
  ld (sdata),hl
  ld a,64
  ld (sy),a
  ld a,8
  ld (sh),a
  call blit
  xor a
  ld (isply),a
  call brakes
  call flames
  ld a,7
  call setbank
  call wheels
  call dust
  jp sparks
; chamas no escape: no arranque, a descer a fundo e quando se levanta o pe depressa
flames:
  ld a,(playing)
  dec a
  ret nz
  ld a,(sfx)
  or a
  ret nz
  ld hl,(spd)
  ld a,(keys)
  ld b,a
  ld a,(okeys)
  ld c,a
  ld a,b
  ld (okeys),a
  bit 2,b
  jr nz,.gas
  bit 2,c               ; acabou de largar o acelerador?
  jr z,.tm
  ld a,h
  cp 2
  jr c,.tm
  ld a,9
  ld (flt),a
.tm:
  ld a,(flt)
  or a
  ret z
  dec a
  ld (flt),a
  jr .on
.gas:
  ld a,h
  or a
  jr z,.on              ; arranque
  dec a
  jr nz,.ft
  ld a,l
  cp 80
  jr c,.on
  ret
.ft:
  ld de,650
  or a
  sbc hl,de
  ret c
.on:
  ld a,(tick)
  ld c,a
  and 3
  cp 3
  ret z                 ; falha de vez em quando
  ld hl,flame
  ld b,$46
  bit 0,c
  jr z,.f1
  ld hl,flame+320
  ld b,$42
.f1:
  ld (sdata),hl
  ld a,b
  ld (sattr),a
  ld hl,(bsx)
  ld de,8
  add hl,de
  ld (sx),hl
  ld a,5
  ld (scols),a
  ld hl,80
  ld (sstr),hl
  ld a,16
  ld (scst),a
  ld a,88
  ld (sy),a
  ld a,8
  ld (sh),a
  ld a,255              ; os blocos do carro ficam estragados: redesenha a seguir
  ld (pkey+2),a
  jp blit
fxsoon:                 ; guarda b, de, hl
  ld a,(playing)
  or a
  ret z
  dec a
  jr nz,.y
  ld a,(sfx)
  or a
  jr nz,.y
  ld a,(keys)
  and $0C
  cp 4
  jr nz,.y              ; trava, ou acelerador solto
  ld a,(px+1)
  add a,73
  cp 147
  jr nc,.y
  ld a,(spd+1)
  cp 2
  jr c,.y
  ret nz
  ld a,(spd)
  cp 650-512
  ret c
.y: ld a,255
  ld (pkey+2),a
  ret
; luzes de travao: a travar, ou a parar depois da meta
brakes:
  ld a,(playing)
  cp 2
  jr z,.on
  dec a
  ret nz
  ld a,(keys)
  bit 3,a
  ret z
.on:
  ld hl,(spd)
  ld a,h
  or l
  ret z
  ld hl,brk
  ld (sdata),hl
  ld hl,(bsx)
  ld (sx),hl
  ld a,PL_COLS
  ld (scols),a
  ld hl,PL_COLS*16
  ld (sstr),hl
  ld a,16
  ld (scst),a
  ld a,4
  ld (sshf),a
  ld a,80
  ld (sy),a
  ld a,8
  ld (sh),a
  ld a,$72              ; vermelho sobre amarelo
  ld (sattr),a
  jp spoil
; po' da berma: a roda de fora a pisar o limite da estrada
dust:
  ld a,(playing)
  dec a
  ret nz
  ld a,(sfx)
  or a
  ret nz
  ld a,(spd+1)
  or a
  ret z
  ld a,(px+1)
  ld hl,(bsx)
  ld de,3
  or a
  jp m,.l
  ld de,48-16+4
  neg
.l: or a
  ret p                 ; mesmo ao centro
  cp -73
  ret nc
  add hl,de
  call pcell
  ld a,(level)
  ld e,a
  ld d,0
  ld hl,dcol
  add hl,de
  ld a,(hl)
  ld (sattr),a
  ld a,(px+1)
  ld hl,pdust
  call pside
  ld b,16
.g: ld (hl),0           ; opaco
  inc hl
  ld a,(de)
  ld (hl),a
  inc hl
  inc de
  djnz .g
  ld a,88
  ld c,8
  jr puff
; faiscas no choque
sparks:
  ld a,(sfx)
  cp 7
  ret c
  xor a
  ld de,48
  call .s2
  ld a,$80
  ld de,-9
.s2:
  push af
  ld hl,(bsx)
  add hl,de
  call pcell
  ld a,(tick)
  rra
  ld a,$46              ; ora amarelas ora brancas
  adc a,0
  ld (sattr),a
  pop af
  ld hl,pspark
  call pside
  ld b,48
.g: ld a,(de)
  cpl
  ld (hl),a             ; transparente onde nao ha faisca
  inc hl
  cpl
  ld (hl),a
  inc hl
  inc de
  djnz .g
  ld a,72
  ld c,24
puff:                   ; a=linha c=altura: 2 colunas de pbuf, alinhadas aos blocos
  ld (sy),a
  ld a,c
  ld (sh),a
  add a,a
  ld (scst),a
  ld hl,pbuf
  ld (sdata),hl
  ld a,2
  ld (scols),a
  dec a
  ld (sshf),a
spoil:                  ; os blocos do carro ficam estragados: redesenha a seguir
  ld a,255
  ld (pkey+2),a
  jp blit
pside:                  ; hl=desenhos (dir 1, dir 2, esq 1, esq 2), a=lado -> de=desenho, hl=pbuf
  ld c,(hl)             ; bytes por desenho
  ld b,0
  inc hl
  rla
  jr nc,.d
  add hl,bc
  add hl,bc
.d: ld a,(tick)
  rra
  jr nc,.e
  add hl,bc
.e: ex de,hl
  ld hl,pbuf
  ret
pcell:
  ld a,l
  and $F8
  ld l,a
  ld (sx),hl
  ret
pdust:  incbin "dust.bin"
pspark: incbin "spark.bin"
dcol: db $04,$06,$47,$01
plattr: db $45,$42,$42,$07

cmpsw:                  ; troca se ord[0].z < ord[1].z
  ld l,(ix+0)
  ld h,(ix+1)
  ld e,(ix+2)
  ld d,(ix+3)
  inc hl
  inc de
  ld a,(de)
  cp (hl)
  ret c
  ret z
  dec hl
  dec de
  ld (ix+0),e
  ld (ix+1),d
  ld (ix+2),l
  ld (ix+3),h
  ret

latscale:               ; bc = c*a/61 (a=61: a propria escala)
  cp 59
  ret nc
  push hl
  push de
  ld e,a
  add a,a
  add a,a
  srl e
  srl e
  add a,e
  ld hl,0
  ld d,h
  ld e,c
  ld b,8
.m: add hl,hl
  rla
  jr nc,.n
  add hl,de
.n: djnz .m
  ld c,h
  pop de
  pop hl
  ret
drawriv:
  push hl
  pop ix
  ld a,(ix+1)
  cp 58
  ret nc
  sub 5
  ret c
  ld e,a
  ld d,0
  ld hl,ztY
  ld a,(pitch)
  or a
  jr z,.y0
  ld b,a
  push de
  ld de,56
.yk: add hl,de
  djnz .yk
  pop de
.y0: add hl,de
  ld a,(hl)
  cp 255                ; escondido atras da lomba
  ret z
  ld (sy),a             ; base (corrigida abaixo)
  ld hl,ztL
  add hl,de
  ld c,(hl)             ; escala lateral
  ld b,0
  ld hl,128
  ld a,(ix+4)
  or a
  jr z,.l0
  jp p,.lp
  neg
  call latscale
  or a
  sbc hl,bc
  jr .l0
.lp: call latscale
  add hl,bc
.l0:
  push hl               ; x
  ld hl,ztC
  ld a,(acurve)
  or a
  jr z,.k0
  ld b,a
  push de
  ld de,56
.k: add hl,de
  djnz .k
  pop de
.k0: add hl,de
  ld a,(hl)
  cp 112                ; ja saiu do ecra na curva
  jr c,.vis
  pop hl
  ret
.vis: ld c,a
  ld b,0
  pop hl
  ld a,(curve)
  or a
  jp p,.kp
  or a
  sbc hl,bc
  jr .kd
.kp: add hl,bc
.kd:
  push hl
  ld hl,ztS
  add hl,de
  ld a,(hl)             ; tamanho -> descritor de 8 bytes
  add a,a
  add a,a
  add a,a
  ld e,a
  ld hl,sprtab
  add hl,de
  ld e,(hl)
  inc hl
  ld d,(hl)
  inc hl
  ld (sdata),de
  ld a,(hl)
  ld (scols),a
  inc hl
  ld a,(hl)
  ld (sh),a
  ld b,a
  add a,a
  ld (scst),a
  inc hl
  ld c,(hl)             ; meia largura
  inc hl
  ld a,(hl)
  ld (sshf),a
  inc hl
  ld e,(hl)
  inc hl
  ld d,(hl)
  ld (sstr),de
  ld a,(sy)
  sub b
  ld (sy),a
  pop hl
  ld b,0
  or a
  sbc hl,bc
  ld (sx),hl
  ld a,(ix+2)           ; cor por rival; o que vai mudar de faixa pisca
  bit 3,a
  jr z,.fixa
  ld a,(tick)
  and 2
  ld a,6
  jr z,.fixa
  ld a,2
.fixa:
  and 7
  or $40
  ld (sattr),a

; desenha (sdata) em sx,sy dentro dos blocos dinamicos
blit:
  ld a,(sx)
  and 7
  ld b,a
  ld a,(sshf)           ; 1,2,4 -> indice de deslocamento
  cp 4
  ld a,b
  jr nz,.h2
  srl a
  jr .hx
.h2: ld a,(sshf)
  dec a
  ld a,0
  jr z,.hx
  ld a,b
  rrca
  rrca
  and 1
.hx:
  ld hl,(sdata)
  ld de,(sstr)
  or a
  jr z,.h0
  ld b,a
.hm: add hl,de
  djnz .hm
.h0: ld (sptr),hl
  ld hl,(sx)
  sra h
  rr l
  sra h
  rr l
  sra h
  rr l
  ld a,l
  ld (scol),a
  xor a
  ld (ccol),a
  ld a,(scols)
  ld b,a
.col:
  push bc
  ld a,(scol)
  cp 32
  call c,column
  ld hl,ccol
  inc (hl)
  ld hl,scol
  inc (hl)
  ld hl,(sptr)
  ld a,(scst)
  ld e,a
  ld d,0
  add hl,de
  ld (sptr),hl
  pop bc
  djnz .col
  ret

column:
  ld a,(sy)
  ld (cy),a
  ld a,(sh)
  ld (crem),a
  ld de,(sptr)          ; de = dados
.seg:
  ld a,(cy)
  cp 96
  ret nc
  ld c,a
  and 7
  ld b,a
  ld a,8
  sub b
  ld b,a
  ld a,(crem)
  cp b
  jr nc,.n1
  ld b,a
.n1:                    ; b = linhas neste bloco
  ld a,b
  ld (cn),a
  ; segmento todo transparente?
  ld h,d
  ld l,e
.tr: ld a,(hl)
  inc a
  jr nz,.solid
  inc hl
  inc hl
  djnz .tr
  ex de,hl
  jp .next
.solid:
  ld a,(cn)             ; meio do segmento: 4 pontos centrais opacos?
  ld h,0
  cp 3
  jr c,.no
  and $FE               ; (n/2)*2
  ld l,a
  add hl,de
  ld a,(hl)
  and $3C
  ld h,0
  jr nz,.no
  inc h
.no: ld a,h
  ld (own),a
  ; celula
  ld a,c
  and $F8               ; linha*8
  ld l,a
  ld h,0
  add hl,hl
  add hl,hl
  ld a,(scol)
  add a,l
  ld l,a
  ld a,h
  add a,high CUR
  ld h,a                ; hl = celula em CUR
  ld a,c                ; banco
  rlca
  rlca
  rlca
  and 7                 ; y>>5
  push de
  ld e,a
  ld d,0
  push hl
  ld hl,tpage
  add hl,de
  ld b,(hl)             ; b = pagina
  inc hl
  inc hl
  inc hl
  ld a,(hl)
  ld (apg),a
  inc hl
  inc hl
  inc hl
  ld a,(cbank)
  cp (hl)
  ld a,(hl)
  call nz,setbank
  inc hl
  inc hl
  inc hl
  ld c,(hl)             ; primeiro id dinamico
  pop hl
  ld a,(own)
  or a
  jr z,.np
  ld a,(isply)
  or a
  jr z,.np
  ; carro do jogador: blocos proprios, reaproveitados enquanto nao se mexe
  ld a,(cy)
  rrca
  rrca
  rrca
  and 3
  ld c,a
  add a,a
  add a,a
  add a,a
  sub c
  ld c,a
  ld a,(ccol)
  add a,c
  ld c,a
  ld a,(pbase)
  add a,c
  ld (hl),a
  ld l,a
  ld a,(pfresh)
  or a
  jp nz,.blank
  pop de
  ld a,(cn)
  add a,a
  add a,e
  ld e,a
  jp nc,.next
  inc d
  jp .next
.np:
  ld a,c
  dec a
  cp (hl)
  jp c,.have
  push hl
  ld hl,pool
  add hl,de
  ld a,(hl)
  inc hl
  inc hl
  inc hl
  cp (hl)
  jp nc,.full
  dec hl
  dec hl
  dec hl
  inc (hl)
  pop hl
  ld c,(hl)
  ld (hl),a             ; novo id
  push hl
  ld h,b
  ld d,b
  ld e,a
  ld a,(own)
  or a
  jr nz,.own1
  ld a,c
  or a
  ld a,1
  ld (own),a
  ld a,c
  jr z,.own1            ; estrada lisa: o carro fica com a cor
  ld l,c
  dup 8
  ld a,(hl)
  ld (de),a
  inc h
  inc d
  edup
  ld a,(apg)
  ld d,a
  ld h,a
  ld a,(hl)             ; mantem a cor do cenario
  ld (de),a
  pop hl
  ld l,(hl)
  jr .ready
.own1:
  pop hl
  ld l,(hl)
  jr .blank
.have:
  ld l,(hl)
  ld a,(own)
  or a
  jr z,.ready
.blank:
  ld a,(cn)
  sub 8
  ld (fast),a
  ld h,b
  jr nz,.fill
  ld a,b
  add a,8
  jr .filled
.fill:
  xor a
  dup 7
  ld (hl),a
  inc h
  edup
  ld (hl),a
  inc h
.filled:
  ld a,(apg)
  ld h,a
  ld a,(sattr)
  or a
  jr nz,.sa
  push hl
  ld a,(cy)
  rrca
  rrca
  rrca
  and 3
  ld e,a
  ld d,0
  ld hl,plattr
  add hl,de
  ld a,(hl)
  pop hl
.sa: ld (hl),a
.ready:
  ld a,(cy)
  and 7
  add a,b
  ld h,a
  pop de
  ld a,(cn)
  ld b,a
  cp 8
  jp nz,.px
  ld a,(own)
  or a
  jr z,.m8
  dup 8
  inc de
  ld a,(de)
  inc de
  ld (hl),a
  inc h
  edup
  jp .next
.m8:
  dup 8
  ld a,(de)
  inc de
  and (hl)
  ld c,a
  ld a,(de)
  inc de
  or c
  ld (hl),a
  inc h
  edup
  jp .next
.px:
  ld a,(de)
  inc de
  and (hl)
  ld c,a
  ld a,(de)
  inc de
  or c
  ld (hl),a
  inc h
  djnz .px
.next:
  ld a,(cn)
  ld b,a
  ld hl,cy
  add a,(hl)
  ld (hl),a
  ld a,(crem)
  sub b
  ld (crem),a
  jp nz,.seg
  ret
.full:
  pop hl
  pop hl
  ld a,(cn)
  add a,a
  ld e,a
  ld d,0
  add hl,de
  ex de,hl
  jp .next

; ---------------------------------------------------------------- so blocos alterados
drawcells:
  ld hl,CUR
  ld de,SHOWN
  ld ix,rowtab
.row:
  ld a,(ix+0)
  or a
  ret z
  exx
  ld c,a
  exx
  ld a,(ix+2)
  ld (.at+1),a
  push hl
  push de
  ld e,(ix+1)
  ld d,0
  ld hl,tpage
  add hl,de
  ld b,(hl)
  inc hl
  inc hl
  inc hl
  ld a,(hl)
  ld (.ap+1),a
  inc hl
  inc hl
  inc hl
  ld a,(cbank)
  cp (hl)
  ld a,(hl)
  call nz,setbank
  ld a,b
  pop de
  pop hl
  exx
  ld b,a
  ld h,a
  ld d,c
  exx
  ld b,4
.c:
  dup 8
  ld a,(de)
  cp (hl)
  call nz,.dr
  inc l
  inc e
  edup
  djnz .c
  ld a,l
  or a
  jr nz,.sp
  inc h
  inc d
.sp:
  inc ix
  inc ix
  inc ix
  jr .row
.dr:
  ld a,(hl)
  ld (de),a
  exx
  ld l,a
  exx
  ld a,l
  add a,64
  exx
  ld e,a
  dup 7
  ld a,(hl)
  ld (de),a
  inc h
  inc d
  edup
  ld a,(hl)
  ld (de),a
.ap: ld h,0
  ld a,(hl)
.at: ld d,0
  ld (de),a
  ld h,b
  ld d,c
  exx
  ret
rowtab:                 ; pagina ecra, banco, pagina atributos
  dup 4
  db $48,0,$59
  edup
  db $48,1,$59, $48,1,$59
  db $50,1,$5A, $50,1,$5A
  dup 4
  db $50,2,$5A
  edup
  db 0

; ---------------------------------------------------------------- montanhas
drawpano:
  ld a,(tick)
  rra
  ret c
  ld a,(panof+1)
  and 63
  ld hl,panold
  cp (hl)
  ret z
  ld (hl),a
  ld hl,pano
  rra
  jr nc,.e
  ld hl,pano+512
.e: and 31
  ld (.o1+1),a
  ld b,a
  ld a,32
  sub b
  ld (.o2+1),a
  ld a,b
  ld (.o3+1),a
  ld de,$4800
  ld a,16
.l:
  push af
  push de
  push hl
.o1: ld bc,0
  add hl,bc
.o2: ld bc,32
  ldir
  pop hl
  push hl
.o3: ld bc,0
  ld a,c
  or a
  jr z,.z
  ldir
.z: pop hl
  ld bc,32
  add hl,bc
  pop de
  inc d
  ld a,d
  cp $50
  jr nz,.ok
  ld de,$4820
.ok: pop af
  dec a
  jr nz,.l
  ret

; ---------------------------------------------------------------- painel
hud:
  ld a,(tleft)
  ld hl,told
  cp (hl)
  jr z,.nt
  ld (hl),a
  cp 11                 ; ultimos 10 segundos a vermelho
  ld c,$46
  jr nc,.c
  ld c,$42
.c:
  push af
  ld a,c
  ld (told2),a
  ld hl,$580E
  call .four
  ld hl,$582E
  call .four
  pop af
  ld c,'0'-1
.d: inc c
  sub 10
  jr nc,.d
  add a,10+'0'
  ld hl,tBuf+1
  ld (hl),a
  dec hl
  ld (hl),c
  ld de,$400E
  jp bigprint
.four:
  ld b,4
.f: ld (hl),a
  inc hl
  djnz .f
  ret
.nt:
  ld a,(tick)
  and 3
  ret nz
  ld a,(stage)
  add a,'0'
  ld de,$4021
  call putc
  ld hl,(score)
  ld de,$403A
dec5: ld bc,-10000
  call dig
  ld bc,-1000
  call dig
dec3: ld bc,-100
  call dig
dec2: ld bc,-10
  call dig
  ld a,l
  add a,'0'
  jr putc
dig: ld a,'0'-1
.d: inc a
  add hl,bc
  jr c,.d
  sbc hl,bc
putc:                   ; a em de (de avanca)
  push hl
  push de
  call glyph
  ld b,8
.p: ld a,(hl)
  ld (de),a
  inc hl
  inc d
  djnz .p
  pop de
  inc e
  pop hl
  ret
glyph:
  sub 32
  ld l,a
  ld h,0
  add hl,hl
  add hl,hl
  add hl,hl
  ld bc,font
  add hl,bc
  ret
print:
  ld a,(hl)
  or a
  ret z
  inc hl
  call putc
  jr print
bigprint:               ; 16x16
  ld a,(hl)
  or a
  ret z
  inc hl
  push hl
  push de
  call glyph
  ld b,8
.r:
  push bc
  ld a,(hl)
  inc hl
  push hl
  ld c,a
  ld b,8
.b: rl c
  push af
  adc hl,hl
  pop af
  adc hl,hl
  djnz .b
  ld a,h
  ld (de),a
  inc e
  ld a,l
  ld (de),a
  inc d
  ld (de),a
  dec e
  ld a,h
  ld (de),a
  inc d
  ld a,d
  and 7
  jr nz,.s
  ld a,d
  sub 8
  ld d,a
  ld a,e
  add a,32
  ld e,a
.s:
  pop hl
  pop bc
  djnz .r
  pop de
  inc e
  inc e
  pop hl
  jr bigprint
scraddr:                ; c=y -> de
  ld a,c
  and 7
  ld d,a
  ld a,c
  and $C0
  rrca
  rrca
  rrca
  or d
  or $40
  ld d,a
  ld a,c
  and $38
  add a,a
  add a,a
  ld e,a
  ret

tHud:   db "FASE",0
tPts:   db "PONTOS",0
tBuf:   db "00",0
tTitle: db "PREGO A FUNDO",0
tPress: db "     CARREGA NUMA TECLA         ",0
tRetry: db "TEMPO ESGOTADO   PRIME UMA TECLA",0
tRec:   db "NOVO RECORDE !",0
tEnd2:  db "PRIME UMA TECLA",0
tWin:   db "FASE COMPLETA",0
tFase:  db "FASE ",0
tNum:   db "1",0
tGoal:  db "CHEGA A META EM    SEGUNDOS",0
tOver:  db "GAME OVER",0
; pista: comprimento/8, curvatura
; comprimento/8, curva, inclinacao (0 descida .. 4 subida)
track1:
  db 22,0,2, 20,2,2, 12,0,3, 14,-2,2, 12,0,1, 22,3,2, 12,0,2, 20,-3,2, 12,0,3, 12,0,1, 18,2,2, 14,-1,2, 0
track2:
  db 14,0,2, 10,0,4, 10,0,0, 24,4,2, 10,0,3, 22,-3,2, 10,0,4, 9,1,0, 20,-4,1, 12,2,3, 14,0,1, 0
track3:
  db 12,0,2, 9,0,4, 9,0,0, 9,1,4, 9,-1,0, 26,-4,2, 10,0,4, 10,0,1, 24,3,3, 9,0,0, 22,4,2, 8,-2,4, 9,-1,0, 0
track4:
  db 10,0,2, 24,4,1, 20,-4,3, 9,0,0, 9,2,4, 9,-1,0, 26,-4,2, 24,4,2, 9,0,4, 9,0,0, 9,-2,4, 22,3,1, 22,-4,1, 10,0,4, 0
T1 equ 56
L1 equ 2136
T2 equ 58
L2 equ 2376
T3 equ 65
L3 equ 2612
T4 equ 75
L4 equ 2848
maxsp: dw 710,680,640,605,570

playing: db 0
level:  db 0
lset:   db 0
score0: dw 0
trk0:   dw 0
tickle: db 0
fcnt:   db 0
lastf:  db 0
told:   db 255
told2:  db 0
keys:   db 0
spk:    db 0
seed:   db 77
panold: dw 0
mirror: db 0
acurve: db 0
rix:    db 0
bsx:    dw 0
okeys:  db 0
flt:    db 0
bipt:   db 0
pbuf:   ds 96
pool:   ds 6
ord:    ds 6
sx:     dw 0
sy:     db 0
sh:     db 0
scols:  db 0
scol:   db 0
sshf:   db 0
scst:   db 0
own:    db 0
apg:    db 0
cbank:  db 0
group:  db 1
isply:  db 0
pfresh: db 0
pbase:  db PC1
pkey:   ds 3
ccol:   db 0
mkey:   db 4
mute:   db 0
ctl:    db 0
record: dw 0
idle:   dw 0
rk:     db 0
fcnt2:  db 0
ay:     ds 12
fast:   db 0
sattr:  db 0
sdata:  dw 0
sstr:   dw 0
sptr:   dw 0
cy:     db 0
crem:   db 0
cn:     db 0
vars:
tick:   db 0
sfx:    db 0
spd:    dw 0
px:     dw 0
phfrac: db 0
fase8:  db 0
score:  dw 0
dleft:  dw 0
pacc:   db 0
pstep:  db 22
bar:    db 0
won:    db 0
warn:   db 0
stage:  db 0
tleft:  db 0
sub50:  db 0
seglen: dw 0
trkp:   dw 0
curve:  db 0
pitch:  db 0
ptarget: db 0
ptime:  db 0
ctarget: db 0
ctime:  db 0
panof:  dw 0
riv:    ds 15
rtgt:   ds 3
nch:    db 0             ; choques com carros neste nivel
varsend:
vars0:
  db 0,0
  dw 0,0
  db 0,0
  dw 0,0
  db 0,22,0,0,0
  db 1,60,50
  dw 0,track1
  db 0,2,2,5,0,4
  dw 0
  dw 20*256,$0167       ; z, velocidade (bits 0-2 = cor)
  db 61
  dw 36*256,$01A5
  db -61
  dw 52*256,$0147
  db 0
  db 0,-61,61           ; faixas de destino (3.o, 2.o, 1.o)
  db 0
  assert $-vars0==varsend-vars

codeend:
IMJ equ $BDBD
IMT equ $BE00
  display "livres em cima: ",/D,IMJ-$
  assert $<=IMJ
  org $BFFF
  db 0
  slot 3
  page 0
  org $C000
  incbin "musicas2.bin"
MLEN2 equ $-$C000
  incbin "musicas3.bin"
; ---- pontuacao (corre na RAM livre, a seguir as musicas)
  disp $BF02+$-$C000-MLEN2
; por segundo: a andar 10, a acelerar 25, a travar 5 (chamada 50 vezes por segundo)
pontos:
  ld hl,(spd)
  ld a,h
  or l
  ret z
  ld a,(keys)
  ld b,1
  bit 3,a
  jr nz,.k
  ld b,5
  bit 2,a
  jr nz,.k
  ld b,2
.k:
  ld hl,pfr
  ld a,(hl)
  add a,b
  cp 10
  jr c,.s
  sub 10
  ld de,1
  ld (hl),a
  jr mais
.s: ld (hl),a
  ret
; choque com um carro (ix): amarelo -50, branco ou azul -25; ao terceiro do nivel, mais -100
choque:
  ld a,(ix+2)
  and 7
  cp 6
  ld de,50
  jr z,.a
  ld e,25
.a:
  call menos
  ld hl,nch
  inc (hl)
  ld a,(hl)
  cp 3
  ret nz
  ld de,100
  jp menos
; nivel ganho sem choques +100; os quatro +500
bonus:
  ld hl,perf
  ld a,(level)
  or a
  jr nz,.n
  ld (hl),a
.n:
  ld a,(nch)
  or a
  ret nz
  inc (hl)
  ld a,(hl)
  ld de,100
  ld hl,tLimpo
  cp 4
  jr nz,.t
  ld de,600
  ld hl,tPerf
.t:
  push hl
  call mais
  pop hl
  ld de,$4040
  jp band
mais:
  ld hl,(score)
  add hl,de
  ld (score),hl
  ret
tLimpo: db "SEM CHOQUES +100",0
tPerf:  db " PERFEITO  +600",0
pfr:    db 0
perf:   db 0
  display "livres na zona alta: ",/D,$BFFE-$
  assert $<=$BFFE
  ent
MLEN3 equ $-$C000-MLEN2
  savebin "bank0m.bin",$C000,MLEN2+MLEN3
  org $F600
  incbin "bank0.bin"
BLEN0 equ $-$F600
  page 4
  org $F600
  incbin "bank4.bin"
BLEN4 equ $-$F600
  page 1
  org $C000
  incbin "bank1.bin"
BLEN1 equ $-$C000
  page 3
  org $C000
  incbin "bank3.bin"
BLEN3 equ $-$C000
  page 6
  org $C000
  incbin "bank6.bin"
BLEN6 equ $-$C000
  page 7
  org $C000
  incbin "bank7.bin"
MENUZ:  incbin "menu.zx0"
  assert $==MSONGS
  incbin "musicas.bin"
FIMZ:   incbin "fim.zx0"
; ---- pneus do jogador a rodar: pneu cheio com um sulco que desce, tanto mais depressa quanto a velocidade
; (os blocos do carro sao reescritos no sitio e marcados para voltar ao ecra)
wheels:
  ld hl,(spd)
  srl h
  rr l
  srl h
  rr l
  ld a,(wacc)
  add a,l
  ld (wacc),a
  jr nc,.q
  ld hl,wph
  inc (hl)
  ld a,(hl)
  cp 3
  jr c,.p
  ld (hl),0
  jr .p
.q:                     ; sulco parado e carro por redesenhar: nada a fazer
  ld a,(pfresh)
  or a
  jr nz,.p
  ld a,(pkey+2)
  inc a
  ret nz
.p:
  ld hl,(bsx)
  inc hl
  call .w
  ld hl,(bsx)
  ld de,38
  add hl,de
.w:                     ; hl = x do pneu (9 pontos de largura)
  inc h
  dec h
  ret nz
  ld a,l
  rrca
  rrca
  rrca
  and 31
  add a,low (CUR+11*32)
  ld c,a                ; c = celula
  ld a,l
  and 7
  add a,a
  add a,a
  ld hl,wtab
  add a,l
  ld l,a
  jr nc,.nc
  inc h
.nc:
  call .t
  inc c
  ld a,c
  and 31
  ret z
.t:                     ; um bloco: (hl) = pneu, sulco
  ld d,(hl)
  inc hl
  ld e,(hl)
  inc hl
  inc d
  dec d
  ret z
  push hl
  ld h,high (CUR+11*32)
  ld l,c
  ld a,(hl)
  cp PC1
  jr c,.f               ; bloco fixo: nao se mexe
  inc h
  inc h
  ld (hl),0             ; obriga a redesenhar
  ld l,a
  ld a,(tpage+2)
  ld h,a
  dup 6
  ld a,(hl)
  or d
  ld (hl),a
  inc h
  edup
  ld a,(wph)
  sub 6
  add a,h
  ld h,a
  ld a,(hl)
  xor e
  ld (hl),a
  inc h
  inc h
  inc h
  ld a,(hl)
  xor e
  ld (hl),a
.f:
  pop hl
  ret
wtab:                   ; por deslocamento: pneu e sulco no 1o bloco, pneu e sulco no 2o
  db 255,127,128,0
  db 127,63,192,128
  db 63,31,224,192
  db 31,15,240,224
  db 15,7,248,240
  db 7,3,252,248
  db 3,1,254,252
  db 1,0,255,254
  display "livres no banco 7: ",/D,$10000-$
  savebin "bank7m.bin",$C000,$-$C000
BLEN7 equ $-$C000
  page 0
  savebin "main.bin",$6000,codeend-$6000
  savesna "rota128.sna",start
