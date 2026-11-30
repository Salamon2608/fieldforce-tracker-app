class NavItemModel {
  final String id;
  final String title;
  final String? subtitle;
  final String icon;
  final String route;

  NavItemModel({
    required this.id,
    required this.title,
    this.subtitle,
    required this.icon,
    required this.route,
  });

  factory NavItemModel.fromJson(Map<String, dynamic> json) {
    return NavItemModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] ?? '',
      subtitle: json['subtitle'],
      icon: json['icon'] ?? 'home',
      route: json['route'] ?? '/',
    );
  }
}

class NavCategoryModel {
  final String id;
  final String title;
  final String? description;
  final List<NavItemModel> items;

  NavCategoryModel({
    required this.id,
    required this.title,
    this.description,
    required this.items,
  });

  factory NavCategoryModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? [];
    return NavCategoryModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] ?? '',
      description: json['description'],
      items: rawItems.map((e) => NavItemModel.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

class NavigationModel {
  final bool isAdmin;
  final List<String> roles;
  final List<String> permissions;
  final Map<String, dynamic> capabilities;
  final List<NavCategoryModel> categories;

  NavigationModel({
    required this.isAdmin,
    required this.roles,
    required this.permissions,
    required this.capabilities,
    required this.categories,
  });

  // Flattened list of all accessible navigation items across categories
  List<NavItemModel> get allItems {
    final list = <NavItemModel>[];
    for (final cat in categories) {
      list.addAll(cat.items);
    }
    return list;
  }

  bool hasItem(String id) {
    return allItems.any((item) => item.id == id);
  }

  bool hasCapability(String cap) {
    return capabilities[cap] == true;
  }

  factory NavigationModel.fromJson(Map<String, dynamic> json) {
    final rawCategories = json['categories'] as List<dynamic>? ?? [];
    final rawRoles = json['roles'] as List<dynamic>? ?? [];
    final rawPerms = json['permissions'] as List<dynamic>? ?? [];

    return NavigationModel(
      isAdmin: json['is_admin'] == true,
      roles: rawRoles.map((e) => e.toString()).toList(),
      permissions: rawPerms.map((e) => e.toString()).toList(),
      capabilities: json['capabilities'] as Map<String, dynamic>? ?? {},
      categories: rawCategories
          .map((e) => NavCategoryModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

