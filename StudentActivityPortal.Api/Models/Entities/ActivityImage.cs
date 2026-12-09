using System;

namespace StudentActivityPortal.Api.Models.Entities;

public partial class ActivityImage
{
    public int ImageId { get; set; }

    public int ActivityId { get; set; }

    public string ImagePath { get; set; } = null!;

    public DateTime CreatedAt { get; set; }

    public virtual Activity Activity { get; set; } = null!;
}
