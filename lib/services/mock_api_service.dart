/// Service giả lập API để demo
class MockApiService {
  /// Giả lập delay network
  Future<void> _delay() async {
    await Future.delayed(const Duration(seconds: 1));
  }

  /// Giả lập API lấy danh sách file cần tải
  Future<List<Map<String, String>>> getDownloadList() async {
    await _delay();

    // Trả về list file PDF demo
    return [
      {
        'url': 'https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf',
        'filename': 'dummy1.pdf',
      },
      {
        'url': 'https://www.hq.nasa.gov/alsj/a17/A17_FlightPlan.pdf',
        'filename': 'apollo17.pdf',
      },
      {
        'url': 'https://unec.edu.az/application/uploads/2014/12/pdf-sample.pdf',
        'filename': 'sample1.pdf',
      },
      {
        'url': 'https://www.orimi.com/pdf-test.pdf',
        'filename': 'test1.pdf',
      },
      {
        'url':
            'https://www.adobe.com/support/products/enterprise/knowledgecenter/media/c4611_sample_explain.pdf',
        'filename': 'adobe_explain.pdf',
      },
      {
        'url': 'https://www.pdf995.com/samples/pdf.pdf',
        'filename': 'pdf995_sample.pdf',
      },
    ];
  }
}
