/**************************************************************************/
/*  native_file_picker.mm                                                 */
/*  Part of pokerecomp. Licensed under the project's own terms.            */
/**************************************************************************/

#include "native_file_picker.h"

#include "core/object/class_db.h"
#include "core/os/os.h"

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

// Picker copies are swept before the next selection and on startup.
static NSString *const kImportsDirectory = @"picked";

@interface GodotDocumentPicker : NSObject <UIDocumentPickerDelegate>
// Whether the picker on screen is the export sheet, whose answer is where a copy
// went rather than a file to take in.
@property(nonatomic) BOOL exporting;
@property(nonatomic) BOOL selectingMultiple;
+ (void)cancel;
+ (void)sweep;
@end

@implementation GodotDocumentPicker

// The controller to present from: the topmost thing already on screen, so the
// picker is not put underneath a sheet the game happens to have open.
- (UIViewController *)topController {
	UIWindow *window = [UIApplication sharedApplication].delegate.window;
	if (!window) {
		for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
			if (![scene isKindOfClass:[UIWindowScene class]]) {
				continue;
			}
			for (UIWindow *candidate in ((UIWindowScene *)scene).windows) {
				if (candidate.isKeyWindow) {
					window = candidate;
					break;
				}
			}
		}
	}
	UIViewController *controller = window.rootViewController;
	while (controller.presentedViewController) {
		controller = controller.presentedViewController;
	}
	return controller;
}

// Presents once nothing is mid-transition. Export .sav opens a picker straight
// from the previous one's answer, while that one is still sliding away, and
// UIKit drops a presentation made then without a word.
- (void)present:(UIViewController *)picker attempts:(int)attempts {
	UIViewController *root = [self topController];
	if (!root) {
		[GodotDocumentPicker cancel];
		return;
	}
	if (root.isBeingDismissed || root.isBeingPresented) {
		if (attempts <= 0) {
			[GodotDocumentPicker cancel];
			return;
		}
		dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)),
				dispatch_get_main_queue(), ^{
					[self present:picker attempts:attempts - 1];
				});
		return;
	}
	[root presentViewController:picker animated:YES completion:nil];
}

- (void)presentWithTypes:(NSArray<UTType *> *)types multiple:(BOOL)multiple {
	dispatch_async(dispatch_get_main_queue(), ^{
		// asCopy leaves iOS to hand over a file the app already owns, in its own
		// temporary directory. Without it the URL is security scoped, has to be
		// opened and released around every read, and may still be in iCloud.
		UIDocumentPickerViewController *picker =
				[[UIDocumentPickerViewController alloc] initForOpeningContentTypes:types
																			asCopy:YES];
		picker.delegate = self;
		picker.allowsMultipleSelection = multiple;
		self.selectingMultiple = multiple;
		self.exporting = NO;
		[self present:picker attempts:30];
	});
}

- (void)presentExportOf:(NSURL *)file {
	dispatch_async(dispatch_get_main_queue(), ^{
		// asCopy leaves the app's own file in place, for the app to delete.
		UIDocumentPickerViewController *picker =
				[[UIDocumentPickerViewController alloc] initForExportingURLs:@[ file ]
																	  asCopy:YES];
		picker.delegate = self;
		self.exporting = YES;
		[self present:picker attempts:30];
	});
}

// The app's own directory for picked files, emptied first. Also emptied when the
// plugin starts: the copy the last session imported from is nobody's until the
// next pick otherwise, and a cartridge is a couple of megabytes of the player's
// storage sitting in a folder the Files app shows them.
+ (void)sweep {
	NSString *user_data = [NSString stringWithUTF8String:OS::get_singleton()->get_user_data_dir().utf8().get_data()];
	NSURL *directory = [[NSURL fileURLWithPath:user_data] URLByAppendingPathComponent:kImportsDirectory];
	[[NSFileManager defaultManager] removeItemAtURL:directory error:nil];
}

- (NSURL *)freshImportsDirectory {
	NSString *user_data = [NSString stringWithUTF8String:OS::get_singleton()->get_user_data_dir().utf8().get_data()];
	NSURL *directory = [[NSURL fileURLWithPath:user_data] URLByAppendingPathComponent:kImportsDirectory];
	NSFileManager *files = [NSFileManager defaultManager];
	[files removeItemAtURL:directory error:nil];
	[files createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:nil];
	return directory;
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller
		didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
	if (urls.count == 0) {
		[GodotDocumentPicker cancel];
		return;
	}
	NSURL *picked = urls.firstObject;
	if (self.exporting) {
		NativeFilePicker *picker = NativeFilePicker::get_singleton();
		if (picker) {
			picker->_deliver_file(String::utf8(picked.path.UTF8String));
		}
		return;
	}
	NSURL *directory = [self freshImportsDirectory];
	PackedStringArray paths;
	for (NSUInteger index = 0; index < urls.count; index++) {
		NSURL *source = urls[index];
		// Different providers can return files with the same name.
		NSURL *folder = [directory URLByAppendingPathComponent:[@(index) stringValue]];
		NSFileManager *files = [NSFileManager defaultManager];
		[files createDirectoryAtURL:folder withIntermediateDirectories:YES attributes:nil error:nil];
		NSURL *destination = [folder URLByAppendingPathComponent:source.lastPathComponent];
		NSError *error = nil;
		if (![files moveItemAtURL:source toURL:destination error:&error] &&
				![files copyItemAtURL:source toURL:destination error:&error]) {
			ERR_PRINT(vformat("Could not take the picked file: %s",
					String::utf8(error.localizedDescription.UTF8String)));
			[files removeItemAtURL:destination error:nil];
			if (!self.selectingMultiple) {
				[GodotDocumentPicker cancel];
				return;
			}
		}
		paths.append(String::utf8(destination.path.UTF8String));
	}
	NativeFilePicker *picker = NativeFilePicker::get_singleton();
	if (picker) {
		if (self.selectingMultiple) {
			picker->_deliver_files(paths);
		} else {
			picker->_deliver_file(paths[0]);
		}
	}
}

- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
	[GodotDocumentPicker cancel];
}

// The singleton is gone once the engine has torn the plugin down, and a picker
// still on screen can answer after that.
+ (void)cancel {
	NativeFilePicker *picker = NativeFilePicker::get_singleton();
	if (picker) {
		picker->_deliver_cancelled();
	}
}

@end

NativeFilePicker *NativeFilePicker::singleton = nullptr;

NativeFilePicker *NativeFilePicker::get_singleton() {
	return singleton;
}

static NSArray<UTType *> *document_types(const PackedStringArray &p_extensions) {
	NSMutableArray<UTType *> *types = [NSMutableArray array];
	for (int i = 0; i < p_extensions.size(); i++) {
		String extension = p_extensions[i].trim_prefix("*").trim_prefix(".");
		if (extension.is_empty()) {
			continue;
		}
		UTType *type = [UTType typeWithFilenameExtension:[NSString stringWithUTF8String:extension.utf8().get_data()]];
		if (type) {
			[types addObject:type];
		}
	}
	// A cartridge extension is not a type any system knows, so the list it
	// resolves to cannot be trusted to contain the player's own file. Data is
	// always offered alongside, which is what keeps every file reachable.
	[types addObject:UTTypeData];
	return types;
}

Error NativeFilePicker::open_file(const String &p_title, const PackedStringArray &p_extensions) {
	[(GodotDocumentPicker *)delegate presentWithTypes:document_types(p_extensions) multiple:NO];
	return OK;
}

Error NativeFilePicker::open_files(const String &p_title, const PackedStringArray &p_extensions) {
	[(GodotDocumentPicker *)delegate presentWithTypes:document_types(p_extensions) multiple:YES];
	return OK;
}

Error NativeFilePicker::export_file(const String &p_path) {
	NSURL *file = [NSURL fileURLWithPath:[NSString stringWithUTF8String:p_path.utf8().get_data()]];
	if (![[NSFileManager defaultManager] fileExistsAtPath:file.path]) {
		return ERR_FILE_NOT_FOUND;
	}
	[(GodotDocumentPicker *)delegate presentExportOf:file];
	return OK;
}

void NativeFilePicker::_deliver_file(const String &p_path) {
	// Deferred rather than emitted here: this is a UIKit callback, and the
	// launcher rebuilds itself out of the signal.
	call_deferred(SNAME("emit_signal"), SNAME("file_selected"), p_path);
}

void NativeFilePicker::_deliver_files(const PackedStringArray &p_paths) {
	call_deferred(SNAME("emit_signal"), SNAME("files_selected"), p_paths);
}

void NativeFilePicker::_deliver_cancelled() {
	call_deferred(SNAME("emit_signal"), SNAME("canceled"));
}

void NativeFilePicker::_bind_methods() {
	ClassDB::bind_method(D_METHOD("open_file", "title", "extensions"), &NativeFilePicker::open_file);
	ClassDB::bind_method(D_METHOD("open_files", "title", "extensions"), &NativeFilePicker::open_files);
	ClassDB::bind_method(D_METHOD("export_file", "path"), &NativeFilePicker::export_file);

	// Named for FileDialog's own, so the one seam that opens a picker can treat
	// the two the same way round.
	ADD_SIGNAL(MethodInfo("file_selected", PropertyInfo(Variant::STRING, "path")));
	ADD_SIGNAL(MethodInfo("files_selected", PropertyInfo(Variant::PACKED_STRING_ARRAY, "paths")));
	ADD_SIGNAL(MethodInfo("canceled"));
}

NativeFilePicker::NativeFilePicker() {
	singleton = this;
	delegate = [[GodotDocumentPicker alloc] init];
	[GodotDocumentPicker sweep];
}

NativeFilePicker::~NativeFilePicker() {
	delegate = nullptr;
	singleton = nullptr;
}
