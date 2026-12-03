import '../../domain/entities/post_forum.dart';

abstract class ForumLocalDataSource {
  List<PostForum> getPosts();
  void replacePosts(List<PostForum> posts);
  void addPost(PostForum post);
  void toggleLike(PostForum post);
}

class ForumLocalDataSourceImpl implements ForumLocalDataSource {
  // Tidak mengisi forum dengan postingan contoh; daftar berasal dari backend.
  List<PostForum> _posts = [];

  @override
  List<PostForum> getPosts() => _posts;

  @override
  void replacePosts(List<PostForum> posts) {
    _posts = posts;
  }

  @override
  void addPost(PostForum post) {
    _posts.insert(0, post);
  }

  @override
  void toggleLike(PostForum post) {
    post.disukai = !post.disukai;
    post.suka += post.disukai ? 1 : -1;
  }
}
