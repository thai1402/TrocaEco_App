import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Escolhi tons marrons para a estética do aplicativo
const Color marromEscuro = Color(0xFF4E342E);
const Color marrom = Color(0xFF795548);
const Color caramelo = Color(0xFFC69C6D);
const Color creme = Color(0xFFFAF5EF);
const Color bege = Color(0xFFEFE3D3);

// Constantes do app
const int creditosPorTroca = 10; // créditos ganhos ao concluir uma troca
const int metaMensal = 3; // meta de trocas por mês
const List<String> estadosDoItem = ['Novo', 'Ótimo', 'Bom', 'Usado'];

// Modelos
class Item {
  String id;
  String nome;
  String descricao; // como está o produto
  String aceita; // o que aceita em troca
  String estado; // Novo, Ótimo, Bom, Usado para o usuário saber o estado do produto
  List<String> fotos; // fotos guardadas como texto para conseguir ser salva (base64)
  String dono;
  bool meu; // true se foi publicado pelo usuário do app
  int preco; // preço em créditos, os usuários terão uma forma de crédito sem pagamento em dinheiro
  bool trocado; // true quando a troca foi concluída
  String? dataTroca;
  bool resgatado; // true quando o usuário resgatou o item de outra pessoa

  Item({
    required this.id,
    required this.nome,
    required this.descricao,
    required this.aceita,
    required this.estado,
    required this.dono,
    List<String>? fotos,
    this.meu = false,
    this.preco = 10,
    this.trocado = false,
    this.dataTroca,
    this.resgatado = false,
  }) : fotos = fotos ?? [];

  // O item vai virar mapa para ser salvo, em texto.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nome': nome,
      'descricao': descricao,
      'aceita': aceita,
      'estado': estado,
      'fotos': fotos,
      'dono': dono,
      'meu': meu,
      'preco': preco,
      'trocado': trocado,
      'dataTroca': dataTroca,
      'resgatado': resgatado,
    };
  }

  // EXPLIQUE: o que este método faz quando o app abre?
  factory Item.fromJson(Map<String, dynamic> json) {
    return Item(
      id: json['id'] ?? '',
      nome: json['nome'] ?? '',
      descricao: json['descricao'] ?? '',
      aceita: json['aceita'] ?? '',
      estado: json['estado'] ?? 'Bom',
      dono: json['dono'] ?? 'Você',
      fotos: List<String>.from(json['fotos'] ?? []),
      meu: json['meu'] ?? false,
      preco: json['preco'] ?? 10,
      trocado: json['trocado'] ?? false,
      dataTroca: json['dataTroca'],
      resgatado: json['resgatado'] ?? false,
    );
  }
}

class Perfil {
  String nome;
  String email;
  String cidade;

  Perfil({required this.nome, required this.email, required this.cidade});

  Map<String, dynamic> toJson() {
    return {'nome': nome, 'email': email, 'cidade': cidade};
  }

  factory Perfil.fromJson(Map<String, dynamic> json) {
    return Perfil(
      nome: json['nome'] ?? '',
      email: json['email'] ?? '',
      cidade: json['cidade'] ?? '',
    );
  }
}

// Itens de exemplo, de doadores fictícios (aparecem na primeira vez que o app abre)
List<Item> itensExemplo() {
  return [
    Item(
      id: 'ex1',
      nome: 'Livro de receitas',
      descricao: 'Capa dura, ótimo estado, sem rasuras e com todas as páginas.',
      aceita: 'Outro livro ou planta',
      estado: 'Ótimo',
      dono: 'Ana',
      preco: 10,
    ),
    Item(
      id: 'ex2',
      nome: 'Vaso de planta',
      descricao: 'Samambaia saudável em vaso de cerâmica marrom.',
      aceita: 'Utensílios de cozinha',
      estado: 'Novo',
      dono: 'Carlos',
      preco: 15,
    ),
    Item(
      id: 'ex3',
      nome: 'Fone de ouvido',
      descricao: 'Com fio, funcionando perfeitamente. Pequenos riscos na haste.',
      aceita: 'Carregador ou cabo USB',
      estado: 'Bom',
      dono: 'Marina',
      preco: 20,
    ),
    Item(
      id: 'ex4',
      nome: 'Mochila escolar',
      descricao: 'Resistente, zíperes novos e sem rasgos. Cor marrom.',
      aceita: 'Material de estudo',
      estado: 'Bom',
      dono: 'João',
      preco: 25,
    ),
    Item(
      id: 'ex5',
      nome: 'Jaqueta jeans',
      descricao: 'Tamanho M, usada poucas vezes, sem manchas.',
      aceita: 'Camiseta ou calça',
      estado: 'Ótimo',
      dono: 'Beatriz',
      preco: 20,
    ),
    Item(
      id: 'ex6',
      nome: 'Luminária de mesa',
      descricao: 'Funciona normalmente, base de madeira com leve desgaste.',
      aceita: 'Decoração',
      estado: 'Usado',
      dono: 'Rafael',
      preco: 10,
    ),
  ];
}

//Estado global do aplicativo
class AppEstado extends ChangeNotifier {
  List<Item> itens = [];
  int saldo = 0;
  Perfil? perfil;

  // Os dados são chamados no main e vão abrir o aceeso no armazenamento procurando a lista dos itens pela chave. Nisso ele vai ler o saldo e o perfil.
  Future<void> carregar() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final textos = prefs.getStringList('itens_v2');
      if (textos == null) {
        // primeira vez que o app abre: começa com os itens de exemplo
        itens = itensExemplo();
      } else {
        itens = textos.map((t) => Item.fromJson(jsonDecode(t))).toList();
      }
      saldo = prefs.getInt('saldo') ?? 0;
      final textoPerfil = prefs.getString('perfil');
      if (textoPerfil != null) {
        perfil = Perfil.fromJson(jsonDecode(textoPerfil));
      }
    } catch (e) {
      // se algo estiver corrompido, recomeça com os exemplos
      itens = itensExemplo();
      saldo = 0;
      perfil = null;
    }
    notifyListeners();
  }

  // EXPLIQUE: passo a passo de como os dados são salvos
  // (três chaves: 'itens_v2', 'saldo' e 'perfil')
  Future<void> salvar() async {
    final prefs = await SharedPreferences.getInstance();
    final textos = itens.map((i) => jsonEncode(i.toJson())).toList();
    await prefs.setStringList('itens_v2', textos);
    await prefs.setInt('saldo', saldo);
    if (perfil != null) {
      await prefs.setString('perfil', jsonEncode(perfil!.toJson()));
    }
  }

  // as ações do usuário
  void adicionarItem(Item item) {
    itens.insert(0, item); // novo item aparece primeiro
    notifyListeners();
    salvar();
  }

  void marcarTrocado(Item item) {
    if (item.trocado) {
      return;
    }
    item.trocado = true;
    item.dataTroca = DateTime.now().toIso8601String();
    saldo = saldo + creditosPorTroca;
    notifyListeners();
    salvar();
  }

  void removerItem(Item item) {
    itens.remove(item);
    notifyListeners();
    salvar();
  }

  bool resgatar(Item item) {
    if (saldo < item.preco || item.resgatado || item.trocado) {
      return false;
    }
    saldo = saldo - item.preco;
    item.resgatado = true;
    notifyListeners();
    salvar();
    return true;
  }

  void salvarPerfil(Perfil novo) {
    perfil = novo;
    notifyListeners();
    salvar();
  }

  // numero usados na tela
  List<Item> get meusItens => itens.where((i) => i.meu).toList();
  List<Item> get resgatados => itens.where((i) => i.resgatado).toList();
  int get totalTrocados => itens.where((i) => i.meu && i.trocado).length;

  // Diferencial criativo: conta só as trocas concluídas no mês atual
  int get trocasDoMes {
    final agora = DateTime.now();
    int contador = 0;
    for (final i in itens) {
      if (i.meu && i.trocado && i.dataTroca != null) {
        final d = DateTime.parse(i.dataTroca!);
        if (d.year == agora.year && d.month == agora.month) {
          contador++;
        }
      }
    }
    return contador;
  }
}

final AppEstado estado = AppEstado();

// Tira acentos e deixa em minúsculas, para a busca achar "calca" ao digitar "calça"
String semAcento(String texto) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const para = 'aaaaaeeeeiiiiooooouuuuc';
  String r = texto.toLowerCase();
  for (int i = 0; i < de.length; i++) {
    r = r.replaceAll(de[i], para[i]);
  }
  return r;
}

bool combinaComBusca(Item item, String busca) {
  if (busca.trim().isEmpty) {
    return true;
  }
  final q = semAcento(busca.trim());
  return semAcento(item.nome).contains(q) ||
      semAcento(item.descricao).contains(q) ||
      semAcento(item.aceita).contains(q) ||
      semAcento(item.dono).contains(q);
}

Future<bool> confirmarRemocao(BuildContext context) async {
  final resposta = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Remover anúncio?'),
        content: const Text('Essa ação não pode ser desfeita.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remover'),
          ),
        ],
      );
    },
  );
  return resposta ?? false;
}

Widget placeholderFoto() {
  return Container(
    color: bege,
    child: const Center(
      child: Icon(Icons.image_outlined, size: 48, color: caramelo),
    ),
  );
}

Widget fotoOuIcone(String? foto) {
  if (foto == null) {
    return placeholderFoto();
  }
  return Image.memory(
    base64Decode(foto),
    fit: BoxFit.cover,
    width: double.infinity,
    height: double.infinity,
    gaplessPlayback: true,
    errorBuilder: (context, erro, pilha) => placeholderFoto(),
  );
}

Widget selo(IconData icone, String texto) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0x33FFFFFF),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 16, color: caramelo),
        const SizedBox(width: 6),
        Text(texto, style: const TextStyle(color: Colors.white, fontSize: 12)),
      ],
    ),
  );
}


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // carrega os dados salvos ANTES de mostrar a primeira tela
  await estado.carregar();
  runApp(const MeuApp());
}

class MeuApp extends StatelessWidget {
  const MeuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TrocaEco',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: marrom, primary: marrom),
        scaffoldBackgroundColor: creme,
        appBarTheme: const AppBarTheme(
          backgroundColor: marromEscuro,
          foregroundColor: Colors.white,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: marrom,
          foregroundColor: Colors.white,
        ),
      ),
      home: const TelaHome(),
    );
  }
}

// Tela inicial do app
class TelaHome extends StatefulWidget {
  const TelaHome({super.key});

  @override
  State<TelaHome> createState() => _TelaHomeState();
}

class _TelaHomeState extends State<TelaHome> {
  String busca = '';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: estado,
      builder: (context, filho) {
        // só mostra itens ainda disponíveis e que combinam com a busca
        final lista = estado.itens
            .where((i) => !i.trocado && !i.resgatado && combinaComBusca(i, busca))
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.recycling, color: caramelo),
                SizedBox(width: 8),
                Text('TrocaEco', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.account_circle, size: 30),
                tooltip: 'Meu perfil',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const TelaPerfil()),
                  );
                },
              ),
            ],
          ),
          body: Column(
            children: [
              Container(
                width: double.infinity,
                color: marromEscuro,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Troque o que você não usa mais',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Dê uma nova vida aos seus itens e ganhe créditos.',
                      style: TextStyle(color: Color(0xFFD7CCC8)),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (valor) {
                        setState(() {
                          busca = valor;
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Buscar itens para troca...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        selo(Icons.stars, '${estado.saldo} créditos'),
                        selo(
                          Icons.flag,
                          'Meta do mês: ${estado.trocasDoMes}/$metaMensal',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Itens disponíveis (${lista.length})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: marromEscuro,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: lista.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            busca.trim().isEmpty
                                ? 'Nenhum item disponível. Que tal anunciar o primeiro?'
                                : 'Nenhum item encontrado para "$busca".',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 220,
                          childAspectRatio: 0.72,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: lista.length,
                        itemBuilder: (context, i) {
                          return CartaoItem(item: lista[i]);
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const TelaAdicionar()),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('Adicionar item'),
          ),
        );
      },
    );
  }
}

class CartaoItem extends StatelessWidget {
  final Item item;
  const CartaoItem({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => TelaDetalhe(item: item)),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  fotoOuIcone(item.fotos.isEmpty ? null : item.fotos.first),
                  if (item.meu)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: marromEscuro,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Seu anúncio',
                          style: TextStyle(color: Colors.white, fontSize: 11),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: marromEscuro,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Aceita: ${item.aceita}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.stars, size: 16, color: caramelo),
                      const SizedBox(width: 4),
                      Text(
                        '${item.preco} créd.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        item.estado,
                        style: const TextStyle(fontSize: 12, color: marrom),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class TelaDetalhe extends StatelessWidget {
  final Item item;
  const TelaDetalhe({super.key, required this.item});

  Future<void> remover(BuildContext context) async {
    final ok = await confirmarRemocao(context);
    if (ok && context.mounted) {
      estado.removerItem(item);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalhes do item')),
      body: ListView(
        children: [
          SizedBox(
            height: 300,
            child: item.fotos.isEmpty
                ? placeholderFoto()
                : PageView(
                    children: [for (final f in item.fotos) fotoOuIcone(f)],
                  ),
          ),
          if (item.fotos.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Center(
                child: Text(
                  '${item.fotos.length} fotos - deslize para ver',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.nome,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: marromEscuro,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    Chip(
                      label: Text('Estado: ${item.estado}'),
                      backgroundColor: bege,
                      side: BorderSide.none,
                    ),
                    Chip(
                      label: Text('${item.preco} créditos'),
                      avatar: const Icon(Icons.stars, size: 16, color: caramelo),
                      backgroundColor: bege,
                      side: BorderSide.none,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Descrição',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(item.descricao.isEmpty ? 'Sem descrição.' : item.descricao),
                const SizedBox(height: 12),
                const Text(
                  'Aceita em troca',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(item.aceita),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.person_outline, color: marrom),
                    const SizedBox(width: 6),
                    Text('Anunciado por ${item.dono}'),
                  ],
                ),
                const SizedBox(height: 24),
                if (item.meu) ...[
                  if (!item.trocado)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          estado.marcarTrocado(item);
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.check_circle),
                        label: Text(
                          'Marcar como trocado (+$creditosPorTroca créditos)',
                        ),
                      ),
                    )
                  else
                    const Text(
                      'Troca concluída.',
                      style: TextStyle(color: marrom, fontWeight: FontWeight.bold),
                    ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => remover(context),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remover anúncio'),
                    ),
                  ),
                ] else ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: estado.saldo >= item.preco
                          ? () {
                              final mensagens = ScaffoldMessenger.of(context);
                              estado.resgatar(item);
                              Navigator.pop(context);
                              mensagens.showSnackBar(
                                SnackBar(
                                  content: Text('Você resgatou "${item.nome}"!'),
                                ),
                              );
                            }
                          : null,
                      icon: const Icon(Icons.shopping_bag_outlined),
                      label: Text('Resgatar por ${item.preco} créditos'),
                    ),
                  ),
                  if (estado.saldo < item.preco)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Você tem ${estado.saldo} créditos. Conclua trocas para ganhar mais.',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Tela para adicionar o item
class TelaAdicionar extends StatefulWidget {
  const TelaAdicionar({super.key});

  @override
  State<TelaAdicionar> createState() => _TelaAdicionarState();
}

class _TelaAdicionarState extends State<TelaAdicionar> {
  final TextEditingController nomeC = TextEditingController();
  final TextEditingController descricaoC = TextEditingController();
  final TextEditingController aceitaC = TextEditingController();
  String estadoEscolhido = 'Bom';
  List<String> fotos = [];

  Future<void> escolherFotos() async {
    final picker = ImagePicker();
    // diminui a qualidade e largura para a foto ocupar pouco espaço salva
    final escolhidas = await picker.pickMultiImage(
      imageQuality: 50,
      maxWidth: 700,
    );
    for (final x in escolhidas) {
      if (fotos.length >= 3) {
        break;
      }
      final bytes = await x.readAsBytes();
      fotos.add(base64Encode(bytes)); // A foto vai se tornar texto para conseguir ser salva
      }
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  void publicar() {
    final nome = nomeC.text.trim();
    if (nome.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dê um nome ao item.')),
      );
      return;
    }
    String aceita = aceitaC.text.trim();
    if (aceita.isEmpty) {
      aceita = 'Qualquer item útil';
    }
    final novo = Item(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      nome: nome,
      descricao: descricaoC.text.trim(),
      aceita: aceita,
      estado: estadoEscolhido,
      fotos: fotos,
      dono: estado.perfil?.nome ?? 'Você',
      meu: true,
      preco: creditosPorTroca,
    );
    estado.adicionarItem(novo);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Adicionar item')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Fotos (até 3)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 100,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (int i = 0; i < fotos.length; i++)
                    Stack(
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          margin: const EdgeInsets.only(right: 8),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: fotoOuIcone(fotos[i]),
                          ),
                        ),
                        Positioned(
                          top: 0,
                          right: 8,
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                fotos.removeAt(i);
                              });
                            },
                            child: const CircleAvatar(
                              radius: 11,
                              backgroundColor: marromEscuro,
                              child: Icon(
                                Icons.close,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (fotos.length < 3)
                    InkWell(
                      onTap: escolherFotos,
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: bege,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo, color: marrom),
                            SizedBox(height: 4),
                            Text('Adicionar', style: TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nomeC,
              decoration: const InputDecoration(
                labelText: 'Nome do item',
                hintText: 'Ex.: Jaqueta jeans',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descricaoC,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Descrição: como está o produto?',
                hintText: 'Tamanho, tempo de uso, defeitos, detalhes...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Estado do item',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                for (final e in estadosDoItem)
                  ChoiceChip(
                    label: Text(e),
                    selected: estadoEscolhido == e,
                    onSelected: (selecionado) {
                      setState(() {
                        estadoEscolhido = e;
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: aceitaC,
              decoration: const InputDecoration(
                labelText: 'O que aceito em troca',
                hintText: 'Ex.: Livro ou planta',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: publicar,
                icon: const Icon(Icons.check),
                label: const Text('Publicar item'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//Aqui é onde vai estr a tela de cadastro do perfil, meta mensal.
class TelaPerfil extends StatefulWidget {
  const TelaPerfil({super.key});

  @override
  State<TelaPerfil> createState() => _TelaPerfilState();
}

class _TelaPerfilState extends State<TelaPerfil> {
  final TextEditingController nomeC = TextEditingController();
  final TextEditingController emailC = TextEditingController();
  final TextEditingController cidadeC = TextEditingController();
  bool editando = false;

  @override
  void initState() {
    super.initState();
    final p = estado.perfil;
    if (p == null) {
      editando = true; // nessa parte ainda não tem cadastro ele vai mostrar o formulário
    } else {
      nomeC.text = p.nome;
      emailC.text = p.email;
      cidadeC.text = p.cidade;
    }
  }

  void salvarCadastro() {
    final nome = nomeC.text.trim();
    final email = emailC.text.trim();
    final cidade = cidadeC.text.trim();
    if (nome.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha seu nome e um e-mail válido.')),
      );
      return;
    }
    estado.salvarPerfil(Perfil(nome: nome, email: email, cidade: cidade));
    setState(() {
      editando = false;
    });
  }

  Widget formulario() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Icon(Icons.account_circle, size: 80, color: marrom),
        const SizedBox(height: 8),
        const Center(
          child: Text(
            'Faça seu cadastro',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: marromEscuro,
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: nomeC,
          decoration: const InputDecoration(
            labelText: 'Nome',
            border: OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: emailC,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'E-mail',
            border: OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: cidadeC,
          decoration: const InputDecoration(
            labelText: 'Cidade',
            border: OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: salvarCadastro,
          child: const Text('Salvar cadastro'),
        ),
      ],
    );
  }

  Widget visualizacao() {
    final p = estado.perfil!;
    double progresso = estado.trocasDoMes / metaMensal;
    if (progresso > 1.0) {
      progresso = 1.0;
    }
    String mensagemMeta;
    if (estado.trocasDoMes >= metaMensal) {
      mensagemMeta = 'Meta do mês batida! Parabéns!';
    } else {
      final faltam = metaMensal - estado.trocasDoMes;
      mensagemMeta = 'Faltam $faltam troca(s) para a meta.';
    }
    final meus = estado.meusItens;
    final resgatados = estado.resgatados;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: marrom,
              child: Text(
                p.nome.isEmpty ? '?' : p.nome[0].toUpperCase(),
                style: const TextStyle(fontSize: 28, color: Colors.white),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.nome,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: marromEscuro,
                    ),
                  ),
                  Text(p.email),
                  if (p.cidade.isNotEmpty) Text(p.cidade),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.stars, color: caramelo),
                    const SizedBox(width: 8),
                    Text(
                      'Saldo: ${estado.saldo} créditos',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Itens que deixaram de ir para o lixo: ${estado.totalTrocados}',
                ),
                const Divider(height: 24),
                Text(
                  'Meta do mês: ${estado.trocasDoMes} de $metaMensal trocas',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progresso,
                  minHeight: 10,
                  color: marrom,
                  backgroundColor: bege,
                ),
                const SizedBox(height: 6),
                Text(mensagemMeta),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Meus anúncios',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: marromEscuro,
          ),
        ),
        if (meus.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Você ainda não anunciou nenhum item.'),
          ),
        for (final i in meus)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: SizedBox(
              width: 52,
              height: 52,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: fotoOuIcone(i.fotos.isEmpty ? null : i.fotos.first),
              ),
            ),
            title: Text(i.nome),
            subtitle: Text(i.trocado ? 'Trocado' : 'Disponível'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => TelaDetalhe(item: i)),
              );
            },
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!i.trocado)
                  IconButton(
                    icon: const Icon(Icons.check_circle_outline),
                    tooltip: 'Marcar como trocado',
                    onPressed: () => estado.marcarTrocado(i),
                  ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Remover',
                  onPressed: () async {
                    final ok = await confirmarRemocao(context);
                    if (ok) {
                      estado.removerItem(i);
                    }
                  },
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        const Text(
          'Itens que resgatei',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: marromEscuro,
          ),
        ),
        if (resgatados.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Você ainda não resgatou nenhum item.'),
          ),
        for (final i in resgatados)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.shopping_bag_outlined, color: marrom),
            title: Text(i.nome),
            subtitle: Text('De ${i.dono} - ${i.preco} créditos'),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: estado,
      builder: (context, filho) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Meu perfil'),
            actions: [
              if (!editando)
                IconButton(
                  icon: const Icon(Icons.edit),
                  tooltip: 'Editar cadastro',
                  onPressed: () {
                    setState(() {
                      editando = true;
                    });
                  },
                ),
            ],
          ),
          body: editando ? formulario() : visualizacao(),
        );
      },
    );
  }
}