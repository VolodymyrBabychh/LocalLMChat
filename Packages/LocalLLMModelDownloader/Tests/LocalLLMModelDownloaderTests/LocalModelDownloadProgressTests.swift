import Testing
@testable import LocalLLMModelDownloader

@Test
func fractionCompletedUsesTotalBytesAndClampsToOne() {
    let progress = LocalModelDownloadProgress(
        downloadedBytes: 60,
        totalBytes: 50
    )
    
    #expect(progress.fractionCompleted == 1)
}

@Test
func fractionCompletedIsNilWhenTotalSizeIsUnknown() {
    let progress = LocalModelDownloadProgress(
        downloadedBytes: 60,
        totalBytes: nil
    )
    
    #expect(progress.fractionCompleted == nil)
}
