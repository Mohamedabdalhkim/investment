import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/post_author_profile.dart';
import '../bloc/feed_bloc.dart';
import '../post_author_profile_presenter.dart';

class PostAuthorProfilePage extends StatefulWidget {
  const PostAuthorProfilePage({super.key, required this.authorUserId});

  final int authorUserId;

  @override
  State<PostAuthorProfilePage> createState() => _PostAuthorProfilePageState();
}

class _PostAuthorProfilePageState extends State<PostAuthorProfilePage> {
  Future<PostAuthorProfile>? _profileFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _profileFuture ??= context.read<FeedBloc>().getPostAuthorProfile(
      widget.authorUserId,
    );
  }

  void _retry() {
    setState(() {
      _profileFuture = context.read<FeedBloc>().getPostAuthorProfile(
        widget.authorUserId,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PostAuthorProfile>(
      future: _profileFuture!,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return buildPostAuthorDetailPage(snapshot.data!);
        }
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: AppColors.grayBg,
            appBar: AppBar(title: const Text('Profile')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Unable to load this profile.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: _retry, child: const Text('Retry')),
                  ],
                ),
              ),
            ),
          );
        }
        return Scaffold(
          backgroundColor: AppColors.grayBg,
          appBar: AppBar(title: const Text('Profile')),
          body: const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}
