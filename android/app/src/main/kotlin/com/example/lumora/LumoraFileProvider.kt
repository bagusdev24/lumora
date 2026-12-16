package com.example.lumora

import androidx.core.content.FileProvider

/** Subclassed, as the FileProvider documentation recommends, to avoid conflicts. */
class LumoraFileProvider : FileProvider(R.xml.lumora_file_paths)
