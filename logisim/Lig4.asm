###############################################################################
#  Lig4_v7.asm  -  LIG 4 (Connect 4) 8x8 para o circuito "mips_v2_bne_lig4.circ"
#  Versao RAPIDA: ~100 ciclos por jogada (a v4 gastava ~700)
#
#  ENTRADA : componente Keyboard do Logisim (clique nele e digite)
#            teclas 0..7 = coluna onde a peca cai  (8, 9 e outras = ignoradas)
#            ENTER       = reinicia o jogo (a qualquer momento)
#  SAIDA   : UMA matriz de LEDs 8x8
#            CIANO    = Jogador 1  (grava 0x000000ff -> LED aceso)
#            VERMELHO = Jogador 2  (grava 0x00ff0000 -> "erro proposital" do mux,
#                                   que a matriz desenha em vermelho)
#
#  REGRAS
#   - jogadores alternam; J1 comeca; a peca cai ate a casa vazia mais baixa
#   - coluna cheia: a jogada e recusada e o MESMO jogador joga de novo
#   - 4 em linha (horizontal, vertical ou diagonal) vence
#   - VITORIA: a matriz apaga tudo e deixa acesos SOMENTE os LEDs da sequencia
#     vencedora (na cor do vencedor). Ela fica na tela, as teclas de coluna
#     sao ignoradas e o jogo so recomeca quando se aperta ENTER.
#   - EMPATE (64 jogadas sem vencedor): o tabuleiro cheio fica na tela ate o
#     ENTER, que apaga tudo e comeca outra partida.
#   - ENTER: o hardware so entrega o nibble baixo do ASCII, entao o programa
#     reconhece 10 (LF, 0x0A) e 13 (CR, 0x0D). Outras teclas com o mesmo nibble
#     (ex.: j, z, m, -) tambem reiniciam.
#
#  COMO FICOU RAPIDO
#   - so confere as pecas em volta da casa jogada (nao varre o tabuleiro)
#   - tabuleiro logico com 16 colunas por linha: as colunas 8..15 e as linhas
#     acima/abaixo ficam sempre vazias e funcionam como "borda", entao nao
#     precisa testar limites
#   - altura de cada coluna guardada (nao procura a casa vazia)
#   - empate = contador de jogadas (nao varre a linha do topo)
#
#  MAPA DE MEMORIA (o hardware usa os 24 bits baixos do endereco)
#     0x10010000 : LEDs.  palavra n = linha*8 + coluna  (4 bytes por palavra)
#     0x00020000 : tabuleiro logico, palavra p = linha*16 + coluna (0/1/2)
#     0x00030000 : altura[8] = proxima linha livre de cada coluna (7..-1)
#
#  REGISTRADORES GLOBAIS
#     $s0 jogadas feitas   $s1 coluna lida   $s2 jogador atual (1/2)
#     $s3 cor J1 (0xff, ciano)   $s4 cor J2 (0xff0000, vermelho)   $k0 cor atual
#     $s5 base LEDs   $s6 base tabuleiro   $s7 base alturas
#  Obs: nenhuma instrucao escreve em $zero com valor diferente de 0, e o
#  "jr" usa o campo rd = $at (descartavel), por seguranca.
###############################################################################
main:
        addi $s5, $zero, 1
        sll  $s5, $s5, 16            # $s5 = 0x00010000  (LEDs)
        addi $s6, $zero, 2
        sll  $s6, $s6, 16            # $s6 = 0x00020000  (tabuleiro)
        addi $s7, $zero, 3
        sll  $s7, $s7, 16            # $s7 = 0x00030000  (alturas)
        addi $s3, $zero, 255         # cor J1 = 0x000000ff (ciano / LED aceso)
        sll  $s4, $s3, 16            # cor J2 = 0x00ff0000 (vermelho / erro do mux)
        jal  apagaLEDs               # matriz apagada ao ligar

novo_jogo:                           # zera tabuleiro, alturas e turno
        add  $s0, $zero, $zero
        addi $s2, $zero, 1           # comeca o jogador 1
        add  $k0, $s3, $zero         # cor do jogador 1
        add  $t0, $s6, $zero
        addi $t1, $s6, 512           # 8 linhas de 64 bytes
limpa:
        sw   $zero, 0($t0)
        sw   $zero, 4($t0)
        sw   $zero, 8($t0)
        sw   $zero, 12($t0)
        sw   $zero, 16($t0)
        sw   $zero, 20($t0)
        sw   $zero, 24($t0)
        sw   $zero, 28($t0)
        addi $t0, $t0, 64
        bne  $t0, $t1, limpa
        addi $t2, $zero, 7           # altura inicial = linha 7 (fundo)
        sw   $t2, 0($s7)
        sw   $t2, 4($s7)
        sw   $t2, 8($s7)
        sw   $t2, 12($s7)
        sw   $t2, 16($s7)
        sw   $t2, 20($s7)
        sw   $t2, 24($s7)
        sw   $t2, 28($s7)

leitura:
        addi $v0, $zero, 5           # syscall 5 = esperar tecla
        syscall
        sll  $zero, $zero, 0         # nop (da tempo de gravar $v0)
        add  $s1, $v0, $zero         # coluna = nibble baixo do ASCII
        addi $t0, $zero, 8
        sub  $t1, $s1, $t0
        srl  $t1, $t1, 31            # 1 se coluna < 8
        beq  $t1, $zero, tecla_esp   # coluna >= 8: ENTER ou tecla invalida
jogada:
        sll  $t3, $s1, 2             # coluna*4
        add  $t0, $t3, $s7           # &altura[coluna]
        lw   $t1, 0($t0)             # linha livre
        srl  $t2, $t1, 31
        bne  $t2, $zero, leitura     # coluna cheia: mesmo jogador joga de novo
        addi $t2, $t1, -1
        sw   $t2, 0($t0)             # altura--
        sll  $t4, $t1, 6             # linha*64
        add  $t4, $t4, $t3
        add  $t6, $t4, $s6           # &tabuleiro[linha*16+coluna]
        sw   $s2, 0($t6)
        sll  $t5, $t1, 5             # linha*32
        add  $t5, $t5, $t3
        add  $t5, $t5, $s5           # &LED[linha*8+coluna]
        sw   $k0, 0($t5)             # acende o LED da peca

        addi $a1, $zero, 4           # horizontal
        jal  conta
        addi $t0, $v0, -4
        srl  $t0, $t0, 31
        beq  $t0, $zero, vitoria
        addi $a1, $zero, 64          # vertical
        jal  conta
        addi $t0, $v0, -4
        srl  $t0, $t0, 31
        beq  $t0, $zero, vitoria
        addi $a1, $zero, 68          # diagonal '\'
        jal  conta
        addi $t0, $v0, -4
        srl  $t0, $t0, 31
        beq  $t0, $zero, vitoria
        addi $a1, $zero, 60          # diagonal '/'
        jal  conta
        addi $t0, $v0, -4
        srl  $t0, $t0, 31
        beq  $t0, $zero, vitoria

        addi $t0, $zero, 63
        beq  $s0, $t0, empate        # 64a jogada sem vencedor
        addi $s0, $s0, 1
        addi $t0, $zero, 3
        sub  $s2, $t0, $s2           # troca o jogador (1 <-> 2)
        add  $t0, $s3, $s4
        sub  $k0, $t0, $k0           # troca a cor
        j    leitura

vitoria:
        jal  apagaLEDs               # tira todas as pecas...
        addi $a1, $zero, 4
        jal  pintaDir                # ...e acende so a(s) sequencia(s) vencedora(s)
        addi $a1, $zero, 64
        jal  pintaDir
        addi $a1, $zero, 68
        jal  pintaDir
        addi $a1, $zero, 60
        jal  pintaDir
        j    fim_jogo                # resultado na matriz, espera ENTER

empate:
        j    fim_jogo                # tabuleiro cheio na matriz, espera ENTER

#------------------------------------------------------------------------------
# tecla_esp: chegou tecla >= 8 durante a partida.  ENTER (10 ou 13) reinicia.
#------------------------------------------------------------------------------
tecla_esp:
        addi $t0, $zero, 10
        beq  $s1, $t0, reinicia
        addi $t0, $zero, 13
        beq  $s1, $t0, reinicia
        j    leitura                 # outra tecla: ignora

#------------------------------------------------------------------------------
# fim_jogo: partida acabada; ignora tudo ate o ENTER
#------------------------------------------------------------------------------
fim_jogo:
        addi $v0, $zero, 5
        syscall
        sll  $zero, $zero, 0
        addi $t0, $zero, 10
        beq  $v0, $t0, reinicia
        addi $t0, $zero, 13
        beq  $v0, $t0, reinicia
        j    fim_jogo

reinicia:
        jal  apagaLEDs               # apaga a matriz...
        j    novo_jogo               # ...e comeca outra partida

#------------------------------------------------------------------------------
# apagaLEDs: LED[0..63] = 0   (usa $t0, $t1)
#------------------------------------------------------------------------------
apagaLEDs:
        add  $t0, $s5, $zero
        addi $t1, $s5, 256
al_loop:
        sw   $zero, 0($t0)
        sw   $zero, 4($t0)
        sw   $zero, 8($t0)
        sw   $zero, 12($t0)
        sw   $zero, 16($t0)
        sw   $zero, 20($t0)
        sw   $zero, 24($t0)
        sw   $zero, 28($t0)
        addi $t0, $t0, 32
        bne  $t0, $t1, al_loop
        jr   $ra

#------------------------------------------------------------------------------
# conta: ($t6 = &tabuleiro[p], $a1 = passo em bytes, $s2 = jogador)
#   $v0 = quantas pecas seguidas (contando a jogada)   $v1 = quantas vem "antes"
#   (usa $t0, $a3)
#------------------------------------------------------------------------------
conta:
        addi $v0, $zero, 1
        add  $v1, $zero, $zero
        add  $a3, $t6, $a1
cf:
        lw   $t0, 0($a3)
        bne  $t0, $s2, cf_fim
        addi $v0, $v0, 1
        add  $a3, $a3, $a1
        j    cf
cf_fim:
        sub  $a3, $t6, $a1
cb:
        lw   $t0, 0($a3)
        bne  $t0, $s2, cb_fim
        addi $v0, $v0, 1
        addi $v1, $v1, 1
        sub  $a3, $a3, $a1
        j    cb
cb_fim:
        jr   $ra

#------------------------------------------------------------------------------
# pintaDir: se ha 4+ seguidas na direcao $a1, acende toda a sequencia (cor $k0)
#------------------------------------------------------------------------------
pintaDir:
        add  $k1, $ra, $zero
        jal  conta
        addi $t0, $v0, -4
        srl  $t0, $t0, 31
        bne  $t0, $zero, pd_fim      # menos de 4: nada a pintar
        add  $t1, $t6, $zero         # inicio = peca - antes*passo
pd_ini:
        beq  $v1, $zero, pd_cel
        sub  $t1, $t1, $a1
        addi $v1, $v1, -1
        j    pd_ini
pd_cel:
        beq  $v0, $zero, pd_fim
        sub  $t2, $t1, $s6           # deslocamento no tabuleiro (bytes)
        srl  $t3, $t2, 6             # linha
        sll  $t5, $t3, 6
        sub  $t5, $t2, $t5           # coluna*4
        sll  $t3, $t3, 5             # linha*32
        add  $t3, $t3, $t5
        add  $t3, $t3, $s5           # &LED
        sw   $k0, 0($t3)
        add  $t1, $t1, $a1
        addi $v0, $v0, -1
        j    pd_cel
pd_fim:
        jr   $k1
