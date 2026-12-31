import 'package:flutter/material.dart';

enum ColorSeed {
  baseColor(Color(0xff6750a4)),
  indigo(Colors.indigo),
  blue(Colors.blue),
  teal(Colors.teal),
  green(Colors.green),
  yellow(Colors.yellow),
  orange(Colors.orange),
  deepOrange(Colors.deepOrange),
  ;

  /// Its name for the person is colorSeedName, by [name].
  const ColorSeed(this.color);
  final Color color;
}
