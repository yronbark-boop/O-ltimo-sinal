# O Último Sinal — protótipo Android (Godot 4)

Protótipo Android-first em Godot 4. O projeto inclui o apartamento inicial de Erick, câmera em terceira pessoa, movimentação móvel, coleta das chaves, interação com a porta e uma sequência cinematográfica de sonho com Helena.

## Abrir
1. Instale Godot 4.3 ou superior.
2. Importe este repositório como projeto existente.
3. Abra `project.godot` e execute `scenes/main.tscn`.

## Estado atual
O apartamento recebeu uma primeira camada de apresentação: iluminação ajustada, oclusão ambiente, acabamentos, cortinas, detalhes de cozinha e banheiro, piso com juntas e objetos decorativos. A abertura agora contém um sonho 3D estilizado com uma silhueta distante de Helena, câmera em aproximação, falas em texto e transição para o apartamento.

**Limitações importantes:** o cenário ainda utiliza muitos volumes e materiais procedurais; Erick ainda usa uma cápsula como corpo provisório; Helena aparece como silhueta, não como modelo final; as falas ainda não têm dublagem. A cena precisa ser executada no Godot e testada em dispositivo Android antes de ser considerada validada ou pronta para apresentação.

## Controles
- Botões direcionais na tela: movimentação.
- INTERAGIR: pegar as chaves ou abrir a porta.
- No editor/PC, o script também aceita as ações `move_left/right/forward/back` quando configuradas no Input Map.

## Próximos passos
- Validar abertura, transição de câmera, iluminação e execução no Godot.
- Ajustar câmera e colisões após teste.
- Adicionar modelos, animações, áudio e sequência de saída para o carro.
- Configurar exportação Android e gerar APK somente após validação.
