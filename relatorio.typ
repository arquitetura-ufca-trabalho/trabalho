#let titulo = [Lig4 em assembly MIPS: da simulação ao processador didático]
#let autores = (
  "Ana Livia de Oliveira Alves",
  "João Kayque Pereira de Souza",
  "José Deyvid Monteiro Pereira",
  "Natanael Januário da Silva",
)
#let local = [Juazeiro do Norte]
#let ano = [2026]
#let professor = [Ramon Santos Nepomuceno]
#let palavras-chave = [arquitetura de computadores; assembly MIPS; entrada e saída mapeada em memória; Lig4.]

#set document(title: titulo, author: autores)
#set text(font: "Times New Roman", size: 12pt, lang: "pt", region: "BR", top-edge: 0.75em, bottom-edge: -0.25em)
#set page(paper: "a4", margin: (top: 3cm, left: 3cm, bottom: 2cm, right: 2cm))
#set par(justify: true, leading: 0.5em, spacing: 0.5em)
#set heading(numbering: "1.1")
#show raw.where(block: false): set text(font: "Times New Roman")
#show heading.where(level: 1): set text(size: 12pt, weight: "bold")
#show heading.where(level: 2): set text(size: 12pt, weight: "bold")
#show heading.where(level: 2): set block(above: 18pt, below: 18pt)
#show heading.where(numbering: none): set align(center)
#show figure.caption: set text(weight: "bold")
#show figure.caption: set align(start)
#set figure.caption(position: top, separator: [ – ])

#align(center)[
  #strong(upper(autores.join(linebreak())))
  #v(18pt)
  #strong(upper(titulo))
  #v(18pt)

  #align(right, block(width: 8cm)[
    #set par(leading: 0pt, spacing: 0pt, justify: true)
    #align(start)[
      Relatório do Projeto Lig4, trabalho da disciplina de Arquitetura e Organização de Computadores.

      #v(12pt)
      Professor: #professor.
    ]
  ])

  #v(1fr)
  #strong(upper(local)) \
  #strong(ano)
]

#pagebreak()

#heading(numbering: none, outlined: false)[RESUMO]
#v(18pt, weak: true)

O jogo Lig4 foi implementado em assembly MIPS para um tabuleiro de 8 × 8 casas. O código-fonte `Lig4.asm` é montado no MARS e a imagem `Lig4.hex` é executada no processador didático simulado pelo Logisim-ITA. O programa mantém o tabuleiro lógico separado da matriz de LEDs e consulta um vetor de alturas para localizar a próxima casa livre de cada coluna. A busca por vitória verifica os alinhamentos que passam pela última peça. Ao vencer, apenas as sequências vencedoras ficam acesas. A imagem foi comparada com uma implementação de referência das regras em 107 sequências de entrada, com vitórias nas quatro direções e uma partida completa empatada.

#v(18pt, weak: true)
*Palavras-chave:* #palavras-chave

#pagebreak()

#show outline.entry: it => link(
  it.element.location(),
  it.indented(strong(it.prefix()), [
    #strong(it.body())#h(0.25em)#box(width: 1fr, it.fill)#h(0.25em)#it.page()
  ]),
)
#outline(title: [SUMÁRIO], indent: 0pt)

#pagebreak()
#set page(
  header: align(right, text(size: 10pt, context counter(page).display("1"))),
  header-ascent: 1cm - 9.5pt,
)

#set par(first-line-indent: (amount: 1.5cm, all: true))

= INTRODUÇÃO

A proposta _Lig4 Game_, da disciplina de Arquitetura e Organização de Computadores da Universidade Federal do Cariri (2026), pede a tradução do jogo de C para assembly MIPS, a execução no MARS e a adaptação ao processador didático do Logisim. Este relatório descreve a versão para o circuito, em que o jogador escolhe a coluna pelo teclado e acompanha a partida na matriz de LEDs.

A versão adotada tem oito linhas e oito colunas, numeradas de 0 a 7. A linha 0 é o topo e a linha 7 é o fundo. Em cada turno, o jogador escolhe uma coluna, e a peça ocupa a casa livre mais baixa. Uma coluna cheia mantém o turno com o mesmo jogador. A vitória ocorre quando quatro ou mais peças da mesma cor formam um alinhamento horizontal, vertical ou diagonal. O preenchimento das 64 casas sem vitória caracteriza empate.

#pagebreak()

= DESENVOLVIMENTO

== Entrada e saída no Logisim

A chamada de sistema 5 aguarda uma tecla no circuito. O programa recebe em `$v0` os quatro bits inferiores do caractere. Uma instrução `nop` após a chamada dá tempo para o circuito concluir a escrita no registrador. Os dígitos de 0 a 7 selecionam as colunas. Os valores 10 e 13 reiniciam a partida, inclusive durante o jogo. Outros caracteres com os mesmos quatro bits inferiores produzem o mesmo efeito.

O processador escreve na matriz de LEDs por meio da instrução `sw`. Cada palavra representa um LED e ocupa quatro bytes. O valor zero apaga o LED. Os valores `0x000000FF` e `0x00FF0000` representam, respectivamente, as peças do primeiro e do segundo jogador.

== Tabuleiro e verificação das jogadas

Em `Lig4.asm`, a saída visual, o tabuleiro lógico e as alturas das colunas ocupam regiões distintas. O Quadro 1 apresenta o mapa usado pelo programa. A matriz de LEDs possui oito palavras por linha. O tabuleiro lógico tem passo de 16 palavras por linha, embora apenas as oito primeiras representem casas. As posições adicionais e as vizinhanças acima e abaixo da área ocupada funcionam como sentinelas quando a memória fora do tabuleiro contém zero.

#figure(
  caption: [Mapa de memória de Lig4.asm],
  supplement: [Quadro],
  kind: "quadro",
  [
    #set text(size: 11pt)
    #set par(first-line-indent: 0pt, leading: 0pt)
    #table(
      columns: (auto, auto, 1fr),
      inset: 5pt,
      align: left,
      table.header([*Região*], [*Endereço-base*], [*Conteúdo*]),
      [Matriz de LEDs], [`0x00010000`], [64 palavras. Índice de palavra igual a 8#emph[l] + #emph[c].],
      [Tabuleiro lógico], [`0x00020000`], [Índice de palavra igual a 16#emph[l] + #emph[c]. Os valores 0, 1 e 2 indicam casa vazia, jogador 1 e jogador 2.],
      [Alturas], [`0x00030000`], [Oito palavras com a próxima linha livre de cada coluna.],
    )
    #align(left)[Fonte: elaboração própria com base em `Lig4.asm`.]
  ],
)

A inicialização limpa os LEDs e as casas jogáveis e atribui a linha 7 a cada posição do vetor de alturas. A cada jogada, o programa consulta diretamente a altura da coluna. Uma altura negativa significa que a coluna está cheia. Havendo uma casa livre, o programa decrementa a altura, registra o jogador no tabuleiro lógico e escreve o valor da cor no endereço correspondente da matriz de LEDs. Assim, localizar a casa de destino exige uma leitura do vetor de alturas, independentemente de quantas peças a coluna contém.

A rotina `conta` parte da última peça e avança nos dois sentidos de cada alinhamento até encontrar um valor diferente do jogador atual. Os passos em bytes são 4, 64, 68 e 60, respectivamente, para a horizontal, a vertical e as duas diagonais. A comparação considera a própria peça e as vizinhas contíguas. Todo novo alinhamento vencedor precisa incluir a peça recém-colocada, pois as demais casas conservam o valor do turno anterior. Isso permite verificar a vitória sem procurar sequências em todas as casas.

Em caso de vitória, `apagaLEDs` limpa a saída visual e `pintaDir` reconstitui os alinhamentos vencedores que passam pela última peça. O tabuleiro lógico permanece disponível durante o redesenho. Se a 64ª jogada for válida e a verificação não apontar vitória, o fluxo segue para o empate e conserva a matriz cheia. A partida encerrada aguarda um comando de reinício.

== Montagem e execução

Para gerar a imagem, seleciona-se _Compact, Text at Address 0_ no MARS 4.5 antes de montar `Lig4.asm`. Com endereço inicial zero, os destinos de salto correspondem às posições da memória de instruções do circuito. Em _File → Dump Memory_, exporta-se o segmento `.text` em _Hexadecimal Text_ e acrescenta-se `v2.0 raw` na primeira linha.

A imagem `Lig4.hex` contém 162 instruções. Ela difere da saída do MARS em três instruções `jr`: o campo `rd` é ajustado para `$at` no processador didático. Na imagem, as duas ocorrências de `03e00008` passam a `03e00808`, e `03600008` passa a `03600808`.

No Logisim-ITA, abre-se `mips-lig4.circ` e carrega-se `Lig4.hex` na RAM de instruções pela opção _Load Image_. Com os pulsos de relógio habilitados, clica-se no componente de teclado e digita-se uma coluna por jogada.

== Verificação funcional

No Logisim-ITA, a sequência `0, 7, 1, 7, 2, 7, 3, 6` confirmou a vitória horizontal do primeiro jogador na sétima jogada. Após o redesenho, apenas os quatro LEDs vencedores permaneceram acesos, e a coluna 6 digitada em seguida foi ignorada. Também foram conferidos o reinício e a manutenção do turno ao tentar jogar em uma coluna cheia.

O empate foi conferido com as 64 jogadas da sequência abaixo. Após a última jogada, o tabuleiro permaneceu cheio e o programa aguardou o reinício.

#align(center)[
  #set par(first-line-indent: 0pt)
  `24237363 40553676 07537062 37376714 05637226 02412610 24400515 54451111`
]

O comando `python3 tests/verificar_lig4.py` compara a imagem hexadecimal com uma implementação de referência das regras em Python. A semente `155698` é usada para gerar uma partida empatada e 100 sequências pseudoaleatórias de 64 entradas. Somadas às seis sequências fixas, foram verificadas 107 sequências, com vitórias na horizontal, na vertical e nas duas diagonais. A comparação inclui o tabuleiro lógico e os valores gravados nos endereços da matriz de LEDs.

Em um teste com oito jogadas consecutivas na coluna 0, o Logisim-ITA levou de 44 a 46 pulsos simulados entre a entrada de cada tecla e o acendimento do LED. A medição foi feita com avanço manual dos pulsos.

#pagebreak()

= CONSIDERAÇÕES FINAIS

Nos testes, `Lig4.hex` reconheceu vitórias nas quatro direções e manteve o tabuleiro cheio ao encerrar a partida empatada. Se o mapa de memória mudar, é preciso manter zeradas as posições que a rotina `conta` consulta fora do tabuleiro. Esses zeros fazem a rotina parar quando chega à borda.
