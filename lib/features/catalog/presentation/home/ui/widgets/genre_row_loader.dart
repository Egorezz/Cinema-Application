import 'dart:async';

import 'package:cinema_app/features/catalog/domain/entities/home_title.dart';
import 'package:cinema_app/features/catalog/presentation/home/bloc/home_cubit.dart';
import 'package:cinema_app/features/catalog/presentation/home/bloc/home_section.dart';
import 'package:cinema_app/features/catalog/presentation/home/bloc/home_state.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/home_carousel_item.dart';
import 'package:cinema_app/features/catalog/presentation/home/ui/widgets/home_section_row.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class GenreRowLoader extends StatefulWidget {
  const GenreRowLoader({
    required this._genreId,
    required this._title,
    required this._toItem,
    super.key,
  });

  final int _genreId;
  final String _title;
  final HomeCarouselItem Function(HomeTitle title) _toItem;

  @override
  State<GenreRowLoader> createState() => _GenreRowLoaderState();
}

class _GenreRowLoaderState extends State<GenreRowLoader> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<HomeCubit>().loadGenreRow(widget._genreId));
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocSelector<HomeCubit, HomeState, HomeSection<HomeTitle>?>(
      selector: (state) => state.genreRows[widget._genreId],
      builder: (context, section) => HomeSectionRow<HomeTitle>(
        section: section,
        title: widget._title,
        toItem: widget._toItem,
        onRetry: context.read<HomeCubit>().retry,
      ),
    );
  }
}
