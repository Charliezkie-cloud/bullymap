namespace backend.DTOs.Categories
{
  public class CreateCategoryRequestDto
  {
    public string? Code { get; set; }
    public string? Name { get; set; }
    public string? IconKey { get; set; }
    public int? SortOrder { get; set; }
    public bool? IsActive { get; set; }
  }
}
