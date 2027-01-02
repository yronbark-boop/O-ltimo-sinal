# O Último Sinal — protótipo Android (Godot 4)

Protótipo Android-first em Godot 4. O projeto inclui o apartamento inicial de Erick, câmera em terceira pessoa, movimentação móvel, interação com objetos e uma sequência cinematográfica de sonho com Helena.

## Abrir
1. Instale Godot 4.3 ou superior.
2. Importe este repositório como projeto existente.
3. Abra `project.godot` e execute `scenes/main.tscn`.

## Estado atual
O apartamento recebeu uma primeira camada de apresentação: iluminação ajustada, oclusão ambiente, acabamentos, cortinas, detalhes de cozinha e banheiro, piso com juntas e objetos decorativos. A abertura contém um sonho 3D estilizado com uma silhueta distante de Helena, câmera em aproximação, falas em texto e transição para o apartamento.

Erick já não usa a cápsula como representação visual do corpo: o personagem foi substituído por uma primeira montagem humanoide articulada, feita com meshes procedurais (cabeça, cabelo, tronco, braços, mãos, pernas e calçados), com balanço procedural de braços e pernas durante a caminhada. Esta é uma base inicial estilizada, não um modelo humano realista nem um rig/asset final.

## Sistema procedural de IK (primeira etapa)
- `scripts/procedural_ik_solver.gd` contém um solver analítico reutilizável de dois segmentos, com alvo limitado ao alcance físico e vetor de referência para escolher o plano de dobra.
- `scripts/humanoid_skeleton.gd` cria uma hierarquia anatômica `Skeleton3D` com ossos de tronco, cabeça, braços, mãos, dedos, pernas e pés; ela já é instanciada no personagem.
- Os braços usam o solver para calcular ombro, cotovelo e pulso; `apply_arm_ik_target("left" ou "right", posição_global)` expõe um ponto de entrada para futuras interações com as duas mãos.
- A animação de caminhada usa alvos de tornozelo e IK de dois segmentos para quadril/joelho, em vez de girar a perna inteira como uma peça rígida.
- A interação da porta recalcula o braço enquanto a maçaneta se desloca.

- O IK de caminhada agora consulta o chão com raycasts para ajustar a altura dos alvos dos pés; em superfícies sem colisão válida, mantém o alvo de animação original.
- `apply_hand_contact_target(side, transform, grip_strength)` oferece uma entrada genérica para alinhar o pulso à pose de contato de um objeto e fechar os dedos; `release_hand_contact(side)` anima a soltura.

## Limitações importantes
- O apartamento, o personagem e o novo IK ainda precisam de inspeção visual e refinamento dentro do Godot.
- A silhueta de Helena é provisória; ela ainda não tem modelo final.
- Os diálogos estão em texto/legendas; não há dublagem implementada.
- A validação GitHub Actions do commit `d693914` concluiu com sucesso: importação/análise do projeto e inicialização headless da cena principal. Isso confirma que o projeto abre sem erro nessa execução automatizada, mas não comprova qualidade visual, skinning, jogabilidade completa, desempenho em celular ou exportação Android.
- O personagem continua sendo uma montagem de meshes primitivas. O `Skeleton3D` anatômico já existe, mas as meshes ainda não estão vinculadas aos ossos: faltam malha humana deformável, pesos de skinning e animações importadas. O IK atual é procedural e não garante sozinho contato perfeito da mão com cada objeto.
- Ainda não há validação de runtime desta alteração nem APK gerado/testado em dispositivo Android.

## Controles
- Botões direcionais na tela: movimentação.
- INTERAGIR: interagir com os objetos disponíveis.
- No editor/PC, o script também aceita as ações `move_left/right/forward/back` quando configuradas no Input Map.

## Próximos passos
- Inspecionar visualmente personagem, apartamento, câmera e colisões no Godot.
- Refinar o modelo e as animações de Erick.
- Substituir a silhueta de Helena por um modelo apropriado e adicionar áudio/dublagem.
- Testar em dispositivo Android, ajustar desempenho e configurar a exportação.
- Gerar e verificar o APK somente após essas etapas.
