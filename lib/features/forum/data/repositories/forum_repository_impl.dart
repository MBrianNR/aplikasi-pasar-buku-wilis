import '../../domain/entities/post_forum.dart';
import '../../domain/repositories/forum_repository.dart';
import '../datasources/forum_local_datasource.dart';
import '../datasources/forum_remote_datasource.dart';

class ForumRepositoryImpl implements ForumRepository {
  final ForumLocalDataSource localDataSource;
  final ForumRemoteDataSource remoteDataSource;

  ForumRepositoryImpl(this.localDataSource, this.remoteDataSource);

  @override
  List<PostForum> getPosts() => localDataSource.getPosts();

  @override
  Future<List<PostForum>> loadPosts() async {
    final posts = await remoteDataSource.getPosts();
    localDataSource.replacePosts(posts);
    return posts;
  }

  @override
  Future<PostForum> addPost(PostForum post) async {
    final created = await remoteDataSource.createPost(post);
    localDataSource.addPost(created);
    return created;
  }

  @override
  Future<List<KomentarForum>> getReplies(int postId) => remoteDataSource.getReplies(postId);

  @override
  Future<KomentarForum> addReply(int postId, String isi) => remoteDataSource.addReply(postId, isi);

  @override
  void toggleLike(PostForum post) => localDataSource.toggleLike(post);
}
