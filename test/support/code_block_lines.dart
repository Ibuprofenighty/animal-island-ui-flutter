import 'package:animal_island_ui/animal_island_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// The paragraphs of the code lines of the one [IslandCodeBlock] on screen,
/// top to bottom. Every line of code is a paragraph of its own.
List<RenderParagraph> codeLines(WidgetTester t) => t
    .renderObjectList<RenderParagraph>(
      find.descendant(
        of: find.descendant(
          of: find.byType(IslandCodeBlock),
          matching: find.byType(SingleChildScrollView),
        ),
        matching: find.byType(RichText),
      ),
    )
    .toList();

/// The code as the block draws it: the line spans with the line breaks
/// between them.
TextSpan codeSpan(WidgetTester t) {
  final lines = codeLines(t);
  return TextSpan(
    children: [
      for (final (i, line) in lines.indexed) ...[
        if (i > 0) const TextSpan(text: '\n'),
        line.text,
      ],
    ],
  );
}

/// The text style every code line is set in.
TextStyle codeStyle(WidgetTester t) => codeLines(t).first.text.style!;

/// The first code line's line box, where the code starts.
Finder codeStart() => find
    .descendant(
      of: find.byType(IslandCodeBlock),
      matching: find.byWidgetPredicate(
        (widget) => '${widget.runtimeType}' == '_CodeLine',
      ),
    )
    .first;
