// Mapa de ícones disponíveis para categorias, metas e botões.
// Os ícones são guardados na base de dados pelo nome (texto).
import 'package:material_ui/material_ui.dart';

const Map<String, IconData> icones = {
  'casa': Icons.home_rounded,
  'transporte': Icons.directions_bus_rounded,
  'comida': Icons.restaurant_rounded,
  'internet': Icons.wifi_rounded,
  'lazer': Icons.sports_esports_rounded,
  'roupa': Icons.checkroom_rounded,
  'escola': Icons.school_rounded,
  'outros': Icons.category_rounded,
  'pao': Icons.bakery_dining_rounded,
  'bebida': Icons.local_drink_rounded,
  'saude': Icons.medical_services_rounded,
  'telefone': Icons.phone_android_rounded,
  'presente': Icons.card_giftcard_rounded,
  'compras': Icons.shopping_bag_rounded,
  'energia': Icons.bolt_rounded,
  'agua': Icons.water_drop_rounded,
  'trabalho': Icons.work_rounded,
  'portatil': Icons.laptop_mac_rounded,
  'viagem': Icons.flight_rounded,
  'estrela': Icons.star_rounded,
  'cofre': Icons.savings_rounded,
  'moto': Icons.two_wheeler_rounded,
  'cabelo': Icons.content_cut_rounded,
  'musica': Icons.headphones_rounded,
};

IconData icone(String? nome) => icones[nome] ?? Icons.category_rounded;
