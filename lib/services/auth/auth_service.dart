import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../chat/chat_service.dart';

class AuthService{

  //instance of auth and firestore
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  //sign in with email and password

  //get current user
  User? getCurrentUser(){
    return _auth.currentUser;
  }


  Future<UserCredential> signInWithEmailAndPassword(String email, password) async{
    try{
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(email: email, password: password);
      //save user if it doesn't exist
      _firestore.collection('Users').doc(userCredential.user!.uid).set({
        'uid': userCredential.user!.uid,
        'email': email,
      });
      return userCredential;
    }on FirebaseAuthException catch(e){
      throw AuthFailure(e);
    }
  }
  //register with email and password
  Future<UserCredential> registerWithEmailAndPassword(String email, password) async{
    try{
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      //save user info in a separate doc
      _firestore.collection('Users').doc(userCredential.user!.uid).set({
        'uid': userCredential.user!.uid,
        'email': email,
      });
      return userCredential;
    }on FirebaseAuthException catch(e){
      throw AuthFailure(e);
    }
  }
  //sign out
  Future<void> signOut() async{
    await _auth.signOut();
  }
  //delete account and everything the user wrote
  Future<void> deleteAccount(String password) async{
    final user = _auth.currentUser!;
    try{
      //firebase only deletes accounts with a recent login, so check it before removing any data
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: user.email!, password: password),
      );
      await _deleteUserData(user.uid);
      await user.delete();
    }on FirebaseAuthException catch(e){
      throw AuthFailure(e);
    }
  }

  //delete sent messages, blocked users and profile
  Future<void> _deleteUserData(String uid) async{
    final userDoc = _firestore.collection('Users').doc(uid);
    final users = await _firestore.collection('Users').get();
    final blockedUsers = await userDoc.collection('BlockedUsers').get();
    final refs = blockedUsers.docs.map((doc) => doc.reference).toList();

    for(final other in users.docs.where((doc) => doc.id != uid)){
      final messages = await _firestore
          .collection('chat_rooms')
          .doc(chatRoomId(uid, other.id))
          .collection('messages')
          .where('senderID', isEqualTo: uid)
          .get();
      refs.addAll(messages.docs.map((doc) => doc.reference));
    }
    //the profile goes last, so a failed attempt can be repeated
    refs.add(userDoc);

    //firestore accepts up to 500 writes per batch
    for(var start = 0; start < refs.length; start += 500){
      final batch = _firestore.batch();
      refs.skip(start).take(500).forEach(batch.delete);
      await batch.commit();
    }
  }
}

//auth error with a message ready to show
class AuthFailure implements Exception{
  final FirebaseAuthException error;
  const AuthFailure(this.error);

  @override
  String toString(){
    switch(error.code){
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'invalid-email':
        return 'Enter a valid email.';
      case 'weak-password':
        return 'The password must have at least 6 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Wrong email or password.';
      case 'missing-password':
      case 'channel-error': //android, when a field is empty
        return 'Enter your email and password.';
      case 'network-request-failed':
        return 'No internet connection.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      default:
        return error.message ?? 'Something went wrong. Try again.';
    }
  }
}
