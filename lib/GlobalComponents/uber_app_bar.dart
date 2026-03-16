import 'package:flutter/material.dart';

class UberAppBar extends StatelessWidget implements PreferredSizeWidget {
  const UberAppBar({super.key, this.actions , this.leading});

  final List<Widget>? actions;
  final Widget? leading;


  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Theme.of(context).colorScheme.secondary,
      elevation: 0,
      title: Text(
        'Uber',
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontSize: 26,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.7,
        ),
      ),
      centerTitle: true,
      actions: actions,
    );
  }
}
