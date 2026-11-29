// Mapa de ícones disponíveis para categorias, metas e botões.
// Os ícones são guardados na base de dados pelo nome (texto).
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

const Map<String, IconData> icones = {
  'casa': PhosphorIconsFill.house,
  'transporte': PhosphorIconsBold.bus,
  'comida': PhosphorIconsBold.forkKnife,
  'internet': PhosphorIconsBold.wifiHigh,
  'lazer': PhosphorIconsBold.gameController,
  'roupa': PhosphorIconsBold.tShirt,
  'escola': PhosphorIconsBold.graduationCap,
  'outros': PhosphorIconsBold.squaresFour,
  'pao': PhosphorIconsBold.bread,
  'bebida': PhosphorIconsBold.beerBottle,
  'saude': PhosphorIconsBold.firstAidKit,
  'telefone': PhosphorIconsBold.deviceMobile,
  'presente': PhosphorIconsBold.gift,
  'compras': PhosphorIconsBold.shoppingBag,
  'energia': PhosphorIconsBold.lightning,
  'agua': PhosphorIconsBold.drop,
  'trabalho': PhosphorIconsBold.briefcase,
  'portatil': PhosphorIconsBold.laptop,
  'viagem': PhosphorIconsBold.airplane,
  'estrela': PhosphorIconsBold.star,
  'cofre': PhosphorIconsBold.piggyBank,
  'moto': PhosphorIconsBold.motorcycle,
  'cabelo': PhosphorIconsBold.scissors,
  'musica': PhosphorIconsBold.headphones,
};

IconData icone(String? nome) => icones[nome] ?? PhosphorIconsBold.squaresFour;
