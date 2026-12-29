import 'package:chat_app/components/my_textfield_show.dart';
import 'package:chat_app/services/auth/auth_service.dart';
import 'package:flutter/material.dart';

class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({super.key});

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final TextEditingController _passwordController = TextEditingController();
  bool _isDeleting = false;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _delete() async{
    if(_passwordController.text.isEmpty){
      setState(() => _error = "Enter your password.");
      return;
    }
    setState(() {
      _isDeleting = true;
      _error = null;
    });
    try{
      await AuthService().deleteAccount(_passwordController.text);
      //close the dialog and settings, the auth gate shows the login page
      if(mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    }catch(e){
      if(!mounted) return;
      setState(() {
        _isDeleting = false;
        _error = e is AuthFailure ? e.toString() : "Something went wrong. Try again.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textStyle = TextStyle(color: colors.primary);

    return AlertDialog(
      scrollable: true,
      title: Text("Delete Account", style: textStyle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Your profile and the messages you sent will be deleted. Enter your password to confirm.", style: textStyle),
          const SizedBox(height: 20),
          MyTextfieldShow(controller: _passwordController, hintText: "Password"),
          if(_error != null) Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(_error!, style: TextStyle(color: colors.error)),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isDeleting ? null : ()=> Navigator.pop(context),
          child: Text("Cancel", style: textStyle),
        ),
        TextButton(
          onPressed: _isDeleting ? null : _delete,
          child: Text(_isDeleting ? "Deleting..." : "Delete", style: textStyle),
        ),
      ],
    );
  }
}
