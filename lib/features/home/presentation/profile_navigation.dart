import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../explore/presentation/bloc/explore_bloc.dart';
import '../domain/entities/post.dart';
import 'pages/post_author_profile_page.dart';

void openPostAuthorProfile(BuildContext context, Post post) {
  final exploreBloc = context.read<ExploreBloc>();
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => BlocProvider.value(
        value: exploreBloc,
        child: PostAuthorProfilePage(authorUserId: post.authorUserId),
      ),
    ),
  );
}
