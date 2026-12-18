import 'post.dart';

class CommentTreeInsertionResult {
  final List<Comment> comments;
  final bool parentFound;
  final bool inserted;
  final bool alreadyPresent;

  const CommentTreeInsertionResult({
    required this.comments,
    required this.parentFound,
    required this.inserted,
    required this.alreadyPresent,
  });
}

bool containsCommentId(List<Comment> comments, int commentId) {
  for (final comment in comments) {
    if (comment.id == commentId ||
        containsCommentId(comment.replies, commentId)) {
      return true;
    }
  }
  return false;
}

List<Comment> replaceCommentInTree(
  List<Comment> comments,
  int commentId,
  Comment updatedComment,
) {
  return comments.map((comment) {
    if (comment.id == commentId) {
      return updatedComment;
    }
    if (comment.replies.isEmpty) {
      return comment;
    }
    return comment.copyWith(
      replies: replaceCommentInTree(comment.replies, commentId, updatedComment),
    );
  }).toList();
}

CommentTreeInsertionResult insertCommentIntoTree(
  List<Comment> comments,
  Comment newComment,
) {
  if (containsCommentId(comments, newComment.id)) {
    return CommentTreeInsertionResult(
      comments: comments,
      parentFound: true,
      inserted: false,
      alreadyPresent: true,
    );
  }

  final parentId = newComment.parentCommentId;
  if (parentId == null) {
    return CommentTreeInsertionResult(
      comments: [...comments, newComment],
      parentFound: true,
      inserted: true,
      alreadyPresent: false,
    );
  }

  var parentFound = false;
  List<Comment> insertInto(List<Comment> nodes) {
    return nodes.map((node) {
      if (parentFound) return node;

      if (node.id == parentId) {
        parentFound = true;
        return node.copyWith(replies: [...node.replies, newComment]);
      }

      if (node.replies.isEmpty) return node;
      final updatedReplies = insertInto(node.replies);
      return parentFound ? node.copyWith(replies: updatedReplies) : node;
    }).toList();
  }

  final updatedComments = insertInto(comments);
  return CommentTreeInsertionResult(
    comments: updatedComments,
    parentFound: parentFound,
    inserted: parentFound,
    alreadyPresent: false,
  );
}
