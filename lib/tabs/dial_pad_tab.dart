// dial_pad_tab.dart - Complete Updated Version
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/crm_contact.dart';
import '../services/crm_service.dart';

class DialPadTab extends StatefulWidget {
  final void Function(String, String, String, String) onCall;
  const DialPadTab({super.key, required this.onCall});

  @override
  State<DialPadTab> createState() => _DialPadTabState();
}

class _DialPadTabState extends State<DialPadTab> {
  final TextEditingController _numberController = TextEditingController();
  late final FocusNode _focusNode;
  bool _isMakingCall = false;
  List<CRMContact> _cachedContacts = [];

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _loadCachedContacts();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) FocusScope.of(context).requestFocus(_focusNode);
    });
  }

  Future<void> _loadCachedContacts() async {
    try {
      _cachedContacts = await CRMService().fetchContacts();
    } catch (e) {
      debugPrint("Failed to cache contacts: $e");
    }
  }

  void appendDigit(String digit) {
    final text = _numberController.text;
    final selection = _numberController.selection;
    final newText = text.replaceRange(selection.start, selection.end, digit);
    _numberController.text = newText;
    _numberController.selection =
        TextSelection.collapsed(offset: selection.start + digit.length);
  }

  void removeAtCursor() {
    final text = _numberController.text;
    final selection = _numberController.selection;
    if (selection.start > 0) {
      final newText = text.replaceRange(selection.start - 1, selection.start, '');
      _numberController.text = newText;
      _numberController.selection =
          TextSelection.collapsed(offset: selection.start - 1);
    }
  }

  void clearNumber() {
    _numberController.clear();
  }

  Future<String> _lookupContactName(String number) async {
    try {
      // First check cached contacts
      final cachedMatch = _cachedContacts.firstWhere(
            (c) => c.phoneNumber == number || c.allPhoneNumbers.contains(number),
        orElse: () => CRMContact(
          id: number,
          name: number,
          phoneNumber: number,
          allPhoneNumbers: [number],
          pictureUrl: '',
        ),
      );

      if (cachedMatch.name != number) {
        return cachedMatch.name;
      }

      // If not found in cache, try fresh fetch
      final freshContacts = await CRMService().fetchContacts();
      final freshMatch = freshContacts.firstWhere(
            (c) => c.phoneNumber == number || c.allPhoneNumbers.contains(number),
        orElse: () => CRMContact(
          id: number,
          name: number,
          phoneNumber: number,
          allPhoneNumbers: [number],
          pictureUrl: '',
        ),
      );

      return freshMatch.name.isNotEmpty ? freshMatch.name : number;
    } catch (e) {
      debugPrint("Contact lookup failed: $e");
      return number;
    }
  }

  // 🐛 Added phone number validation
  bool _isValidPhoneNumber(String number) {
    final cleaned = number.replaceAll(RegExp(r'[^\d+]'), '');
    return cleaned.length >= 7 && cleaned.length <= 15;
  }

  Future<void> _makeCall() async {
    final number = _numberController.text.trim();

    // 🐛 Added validation check
    if (!_isValidPhoneNumber(number)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a valid phone number")),
      );
      return;
    }

    if (number.isEmpty || _isMakingCall) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a number")),
      );
      return;
    }

    setState(() => _isMakingCall = true);

    try {
      final phoneGranted = await Permission.phone.isGranted;
      final micGranted = await Permission.microphone.isGranted;

      if (!phoneGranted || !micGranted) {
        final statuses = await [Permission.phone, Permission.microphone].request();
        if (!statuses.values.every((s) => s.isGranted)) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Phone & Mic permission is required")),
            );
          }
          return;
        }
      }

      final displayName = await _lookupContactName(number);
      final script = "Calling $displayName";
      final myDetails = "Business call";

      widget.onCall(displayName, number, script, myDetails);
    } catch (e) {
      debugPrint("Error making call: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error making call: ${e.toString()}")),
        );
      }
    } finally {
      if (mounted) setState(() => _isMakingCall = false);
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _numberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 30),
                  // Number display with clear button
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _numberController,
                            focusNode: _focusNode,
                            autofocus: true,
                            showCursor: true,
                            readOnly: false,
                            keyboardType: TextInputType.none,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: "Enter number",
                            ),
                          ),
                        ),
                        if (_numberController.text.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: clearNumber,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildDialPad(),
                ],
              ),
            ),
          ),
          _buildCallButton(),
        ],
      ),
    );
  }

  Widget _buildDialPad() {
    return Column(
      children: [
        _buildRow(["1", "2", "3"], ["", "ABC", "DEF"]),
        _buildRow(["4", "5", "6"], ["GHI", "JKL", "MNO"]),
        _buildRow(["7", "8", "9"], ["PQRS", "TUV", "WXYZ"]),
        _buildRow(["*", "0", "#"], ["", "+", ""]),
      ],
    );
  }

  Widget _buildCallButton() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20, top: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            icon: const Icon(Icons.backspace, size: 28),
            onPressed: removeAtCursor,
          ),
          FloatingActionButton(
            backgroundColor: _isMakingCall ? Colors.grey : Colors.green,
            child: _isMakingCall
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation(Colors.white),
                strokeWidth: 2,
              ),
            )
                : const Icon(Icons.call, size: 28),
            onPressed: _isMakingCall ? null : _makeCall,
          ),
          const SizedBox(width: 48), // Balance the layout
        ],
      ),
    );
  }

  Widget _buildRow(List<String> numbers, List<String> letters) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(
          numbers.length,
              (i) => _buildDialButton(numbers[i], letters[i]),
        ),
      ),
    );
  }

  Widget _buildDialButton(String number, String letters) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => appendDigit(number),
        borderRadius: BorderRadius.circular(40),
        child: Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(shape: BoxShape.circle),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                number,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w500),
              ),
              if (letters.isNotEmpty)
                Text(
                  letters,
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
            ],
          ),
        ),
      ),
    );
  }
}