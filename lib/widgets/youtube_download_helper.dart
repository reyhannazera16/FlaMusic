import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';

class YouTubeDownloadHelper extends StatefulWidget {
  @override
  _YouTubeDownloadHelperState createState() => _YouTubeDownloadHelperState();
}

class _YouTubeDownloadHelperState extends State<YouTubeDownloadHelper> {
  bool _isYtDlpAvailable = false;
  bool _isChecking = true;
  String _ytDlpVersion = '';

  @override
  void initState() {
    super.initState();
    _checkYtDlp();
  }

  Future<void> _checkYtDlp() async {
    try {
      final result = await Process.run('yt-dlp', ['--version']);
      setState(() {
        _isYtDlpAvailable = result.exitCode == 0;
        _ytDlpVersion = result.stdout.toString().trim();
        _isChecking = false;
      });
    } catch (e) {
      setState(() {
        _isYtDlpAvailable = false;
        _isChecking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Checking download capabilities...'),
            ],
          ),
        ),
      );
    }

    if (_isYtDlpAvailable) {
      return Card(
        color: Colors.green[50],
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green),
                  SizedBox(width: 8),
                  Text(
                    'Download Ready',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green[700],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Text('yt-dlp version: $_ytDlpVersion'),
              Text('YouTube downloads are fully supported.'),
            ],
          ),
        ),
      );
    }

    return Card(
      color: Colors.orange[50],
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning, color: Colors.orange),
                SizedBox(width: 8),
                Text(
                  'Download Setup Required',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.orange[700],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            Text(
              'To download music from YouTube, please install yt-dlp:',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            SizedBox(height: 12),
            _buildInstallationSteps(),
            SizedBox(height: 16),
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: _checkYtDlp,
                  icon: Icon(Icons.refresh),
                  label: Text('Check Again'),
                ),
                SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: _copyInstallCommand,
                  icon: Icon(Icons.copy),
                  label: Text('Copy Command'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstallationSteps() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStep('1', 'Open Command Prompt as Administrator'),
        _buildStep('2', 'Run: pip install yt-dlp'),
        _buildStep('3', 'Wait for installation to complete'),
        _buildStep('4', 'Restart this app'),
        SizedBox(height: 8),
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'pip install yt-dlp',
                  style: TextStyle(fontFamily: 'monospace', fontSize: 14),
                ),
              ),
              IconButton(
                icon: Icon(Icons.copy, size: 18),
                onPressed: _copyInstallCommand,
                tooltip: 'Copy command',
              ),
            ],
          ),
        ),
        SizedBox(height: 8),
        Text(
          'Alternative: Download from GitHub releases page',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildStep(String number, String text) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: Colors.orange[100],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                number,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange[700],
                ),
              ),
            ),
          ),
          SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  void _copyInstallCommand() {
    Clipboard.setData(ClipboardData(text: 'pip install yt-dlp'));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Command copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}
