import 'package:flutter/foundation.dart';

import '../../domain/entities/post_forum.dart';
import '../../domain/repositories/forum_repository.dart';

class ForumViewModel extends ChangeNotifier {
  final ForumRepository repository;

  List<PostForum> _posts;
  bool sedangMemuat = false;
  String? errorMuat;

  ForumViewModel({required this.repository}) : _posts = repository.getPosts();

  List<PostForum> get posts => _posts;

  Future<void> muatUlang() async {
    sedangMemuat = true;
    errorMuat = null;
    notifyListeners();
    try {
      _posts = await repository.loadPosts();
    } catch (error) {
      errorMuat = error.toString();
    } finally {
      sedangMemuat = false;
      notifyListeners();
    }
  }

  Future<PostForum> buatPost({
    required String nama,
    required String judul,
    required String isi,
    String avatar = 'assets/images/avatar_default.jpg',
  }) {
    final post = PostForum(
      judul: judul.trim(),
      nama: nama,
      waktu: 'Baru saja',
      avatar: avatar,
      isi: isi.trim(),
    );
    return repository.addPost(post).then((created) {
      _posts = repository.getPosts();
      notifyListeners();
      return created;
    });
  }

  Future<void> muatBalasan(PostForum post) async {
    if (post.id == null) return;
    final replies = await repository.getReplies(post.id!);
    post.gantiBalasan(replies);
    notifyListeners();
  }

  Future<void> tambahBalasan(PostForum post, {required String isi}) async {
    if (post.id == null) {
      throw Exception('Topik ini belum tersimpan di server. Muat ulang forum lalu coba lagi.');
    }
    final reply = await repository.addReply(post.id!, isi.trim());
    post.tambahBalasan(reply);
    notifyListeners();
  }

  void toggleLike(PostForum p) {
    repository.toggleLike(p);
    notifyListeners();
  }
}
