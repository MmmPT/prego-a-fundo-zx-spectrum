; Leitor de cassete com animacao. O tempo de espera entre impulsos (354 T) e' usado para mexer no ecra.
  device ZXSPECTRUM128
  org $8000
begin:
  di
  ld sp,$BFFE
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
  jr nz,fail
  exx
  ld hl,anim
  ld b,0
  exx
  ld iyl,BPS
  ld iyh,0
  ld hl,blocks
.b:
  ld a,(hl)
  or a
  jp z,GAME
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
  call ldbytes
  pop hl
  jr c,.b
fail: ld a,2
  out ($FE),a
  jr fail
pg: ld bc,$7FFD
  out (c),a
  ld hl,$C000
  ret

; ---------------- como na ROM, mas com "work" em vez das esperas
ldbytes:
  scf
  inc d
  ex af,af'
  dec d
  in a,($FE)
  rra
  and $20
  or 2
  ld c,a
  cp a
.break:
  jr nz,.fim
.start:
  call edge1
  jr nc,.start
  ld hl,3500            ; ~0,4 s para a fita estabilizar
.wait:
  call work
  dec hl
  ld a,h
  or l
  jr nz,.wait
  ld h,a
  ld b,$9C
  call edge2
  jr nc,.start
.leader:
  ld b,$9C
  call edge2
  jr nc,.start
  ld a,$C6
  cp b
  jr nc,.start
  inc h
  jr nz,.leader
.sync:
  ld b,$C9
  call edge1
  jr nc,.start
  ld a,b
  cp $D4
  jr nc,.sync
  call edge1
  ret nc
  ld a,c
  xor 3
  ld c,a
  ld h,0
  ld b,$B0
  jr .marker
.loop:
  ex af,af'
  jr nz,.flag
  ld (ix+0),l
  inc ix
  dec iyl               ; conta bytes -> segundos
  jr nz,.cnt
  ld iyl,BPS
  inc iyh
.cnt:
  xor a                 ; Z e carry como a rotina espera no byte seguinte
  scf
  jr .dec
.flag:
  rl c
  xor l
  jr nz,.fim
  ld a,c
  rra
  ld c,a
  inc de
.dec:
  dec de
  ex af,af'
  ld b,$B2
.marker:
  ld l,1
.bits:
  call edge2
  ret nc
  ld a,$CB
  cp b
  rl l
  ld b,$B0
  jp nc,.bits
  ld a,h
  xor l
  ld h,a
  ld a,d
  or e
  jr nz,.loop
  ld a,h
  cp 1
  ret
.fim: or a
  ret

edge2:
  call edge1
  ret nc
edge1:
  call work
  and a
.s:
  inc b
  ret z
  ld a,$7F
  in a,($FE)
  rra
  ret nc
  xor c
  and $20
  jr z,.s
  ld a,c
  cpl
  ld c,a
  and 7
  or 8
  out ($FE),a
  scf
  ret

; ---------------- cerca de 337 T em qualquer caminho
work:
  exx
  ld a,b
  or a
  jr nz,.idle
  ld e,(hl)
  inc hl
  ld d,(hl)
  inc hl
  ld a,d
  cp 2
  jr c,.ctl
  dup 2
  ld a,(hl)
  inc hl
  ld (de),a
  ld e,(hl)
  inc hl
  ld d,(hl)
  inc hl
  edup
  ld a,(hl)
  inc hl
  ld (de),a
  exx
  ld a,W1
  jr .burn
.ctl:
  inc hl
  or a
  jr nz,.rst
  ld b,e
  exx
  ld a,W2
  jr .burn
.rst:
  ld hl,anim
  exx
  ld a,W2
.burn:
  dec a
  jr nz,.burn
  ret
.idle:
  dec b
  ld a,(st)
  or a
  jr nz,.busy
  or iyh
  jr nz,.sec
  exx
  ld a,W3
  jr .burn
.sec:                   ; menos um segundo
  dec iyh
  push hl
  ld hl,dig+2
  ld c,3
.dg:
  ld a,(hl)
  sub 8
  jr nc,.ok
  ld (hl),72
  dec hl
  dec c
  jr nz,.dg
  inc hl
  xor a
  ld (hl),a
  inc hl
  ld (hl),a
  inc hl
.ok: ld (hl),a
  ld a,1
  ld (st),a
  pop hl
  exx
  ld a,W4
  jr .burn
.busy:
  push hl
  cp 9
  jr nc,.bar
  ld c,a                ; uma linha dos tres algarismos
  dec c
  inc a
  ld (st),a
  ld a,$50
  or c
  ld d,a
  ld e,$D1
  ld h,high digits
  ld a,(dig)
  add a,c
  ld l,a
  ld a,(hl)
  ld (de),a
  inc e
  ld a,(dig+1)
  add a,c
  ld l,a
  ld a,(hl)
  ld (de),a
  inc e
  ld a,(dig+2)
  add a,c
  ld l,a
  ld a,(hl)
  ld (de),a
  pop hl
  exx
  ld a,W5
  jp .burn
.bar:
  jr nz,.draw
  ld hl,(acc)           ; avanca a barra
  ld de,STEP
  add hl,de
  ld a,h
  ld h,0
  ld (acc),hl
  or a
  jr z,.nob
  ld (todo),a
  ld a,10
  ld (st),a
  pop hl
  exx
  ld a,W6
  jp .burn
.nob:
  ld (st),a
  pop hl
  exx
  ld a,W6
  jp .burn
.draw:
  sub 10                ; 0-4: linhas da barra
  cp 5
  jr z,.next
  add a,$51
  ld h,a
  ld a,(bpos)
  ld l,a
  ld a,(mask)
  or (hl)
  ld (hl),a
  ld hl,st
  inc (hl)
  pop hl
  exx
  ld a,W7
  jp .burn
.next:
  ld hl,mask
  rrc (hl)
  jr nc,.nc
  ld hl,bpos
  inc (hl)
.nc:
  ld hl,todo
  dec (hl)
  ld a,0
  jr z,.dn
  ld a,10
.dn: ld (st),a
  pop hl
  exx
  ld a,W7
  jp .burn
st:   db 0
acc:  dw 0
todo: db 0
bpos: db $E1
mask: db $80
  include "carrega.inc"
anim: incbin "anim.bin"
  align 256
digits: incbin "font.bin",128,80
  assert $<=$9600
  display "fim do carregador: ",$
  savebin "carrega.bin",begin,$-begin
