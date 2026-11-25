package com.pet.funeral.controller;

import com.pet.funeral.common.BizException;
import com.pet.funeral.common.Result;
import com.pet.funeral.common.UserContext;
import com.pet.funeral.entity.SysFile;
import com.pet.funeral.mapper.SysFileMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.File;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.UUID;

/**
 * 通用上传。文件落在项目根 uploads/&lt;bizType&gt;/yyyyMMdd/ 下，
 * 返回的 url 形如 /uploads/pet/20261031/xxx.jpg，前端直接用作图片地址。
 *
 * 说明：视频（单独火化的过程录像）与图片分开校验，视频上限 200MB。
 */
@RestController
@RequestMapping("/api/file")
public class FileController {

    @Autowired private SysFileMapper fileMapper;

    @Value("${app.upload-dir:./uploads}")
    private String uploadDir;

    private static final String[] IMG = {".jpg", ".jpeg", ".png", ".webp", ".gif"};
    private static final String[] VIDEO = {".mp4", ".mov", ".webm"};

    @PostMapping("/upload")
    public Result<Map<String, Object>> upload(@RequestParam("file") MultipartFile file,
                                              @RequestParam(value = "bizType", defaultValue = "common") String bizType) {
        if (file == null || file.isEmpty()) throw new BizException("请选择文件");
        String origin = file.getOriginalFilename() == null ? "file" : file.getOriginalFilename();
        String ext = "";
        int dot = origin.lastIndexOf('.');
        if (dot >= 0) ext = origin.substring(dot).toLowerCase();

        boolean isImg = false, isVideo = false;
        for (String a : IMG) if (a.equals(ext)) isImg = true;
        for (String a : VIDEO) if (a.equals(ext)) isVideo = true;
        if (!isImg && !isVideo) throw new BizException("只允许上传 jpg / png / webp / gif 图片或 mp4 / mov / webm 视频");
        long limit = isVideo ? 200L * 1024 * 1024 : 20L * 1024 * 1024;
        if (file.getSize() > limit) throw new BizException(isVideo ? "视频不能超过 200MB" : "图片不能超过 20MB");

        String day = LocalDate.now().format(DateTimeFormatter.ofPattern("yyyyMMdd"));
        String name = UUID.randomUUID().toString().replace("-", "") + ext;
        File dir = new File(uploadDir, bizType + File.separator + day);
        if (!dir.exists() && !dir.mkdirs()) throw new BizException("上传目录创建失败");
        File target = new File(dir, name);
        try {
            file.transferTo(target.getAbsoluteFile());
        } catch (Exception e) {
            throw new BizException("文件保存失败：" + e.getMessage());
        }

        String url = "/uploads/" + bizType + "/" + day + "/" + name;
        SysFile f = new SysFile();
        f.setBizType(bizType);
        f.setOriginName(origin);
        f.setStoragePath(url);
        f.setFileSize(file.getSize());
        f.setMimeType(file.getContentType());
        f.setUploaderId(UserContext.id());
        f.setCreateTime(LocalDateTime.now());
        fileMapper.insert(f);

        Map<String, Object> data = new LinkedHashMap<>();
        data.put("fileId", f.getId());
        data.put("url", url);
        return Result.ok(data);
    }
}
