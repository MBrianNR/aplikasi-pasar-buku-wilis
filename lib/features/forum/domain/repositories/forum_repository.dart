import '../entities/post_forum.dart';

abstract class ForumRepository {
  List<PostForum> getPosts();
  Future<List<PostForum>> loadPosts();
  Future<PostForum> addPost(PostForum post);
  Future<List<KomentarForum>> getReplies(int postId);
  Future<KomentarForum> addReply(int postId, String isi);
  void toggleLike(PostForum post);
}
