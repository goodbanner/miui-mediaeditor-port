.class public Lmiui/os/Build;
.super Ljava/lang/Object;
.source "Build.java"

.field public static final IS_DEVELOPMENT_VERSION:Z
.field public static final IS_MIUI_LITE_VERSION:Z
.field public static final IS_ALPHA_BUILD:Z
.field public static final IS_INTERNATIONAL_BUILD:Z
.field public static final IS_GLOBAL_BUILD:Z
.field public static final IS_STABLE_VERSION:Z

.method public constructor <init>()V
    .registers 1
    invoke-direct {p0}, Ljava/lang/Object;-><init>()V
    return-void
.end method

.method static constructor <clinit>()V
    .registers 2
    const/4 v0, 0x0
    sput-boolean v0, Lmiui/os/Build;->IS_DEVELOPMENT_VERSION:Z
    sput-boolean v0, Lmiui/os/Build;->IS_MIUI_LITE_VERSION:Z
    sput-boolean v0, Lmiui/os/Build;->IS_ALPHA_BUILD:Z
    sput-boolean v0, Lmiui/os/Build;->IS_INTERNATIONAL_BUILD:Z
    sput-boolean v0, Lmiui/os/Build;->IS_GLOBAL_BUILD:Z
    const/4 v0, 0x1
    sput-boolean v0, Lmiui/os/Build;->IS_STABLE_VERSION:Z
    return-void
.end method
