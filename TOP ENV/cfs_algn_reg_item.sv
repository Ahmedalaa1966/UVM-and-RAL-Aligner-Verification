`ifndef CFS_ALGN_REG_ITEM_SV
  `define CFS_ALGN_REG_ITEM_SV

  //Register access, decoded field by field - used only for transaction recording
  class cfs_algn_reg_item extends uvm_sequence_item;

    //Direction of the access
    uvm_access_e kind;

    //Name of the accessed register
    string reg_name;

    //Status of the access
    uvm_status_e status;

    //Names, values and sizes of the register fields
    string         field_names[$];
    uvm_reg_data_t field_values[$];
    int unsigned   field_sizes[$];

    `uvm_object_utils(cfs_algn_reg_item)

    function new(string name = "");
      super.new(name);
    endfunction

    //Short text shown in the box of the transaction in the waveform
    virtual function string get_tr_label();
      string result = $sformatf("%0s %0s", kind == UVM_WRITE ? "WRITE" : "READ", reg_name);

      foreach(field_names[idx]) begin
        result = $sformatf("%0s %0s:%0h", result, field_names[idx], field_values[idx]);
      end

      if(status != UVM_IS_OK) begin
        result = {result, " ERR"};
      end

      return result;
    endfunction

    //Function to record the item as a UVM transaction (shown in the waveform)
    virtual function void do_record(uvm_recorder recorder);
      super.do_record(recorder);

      recorder.record_string("dir",    kind == UVM_WRITE ? "WRITE" : "READ");
      recorder.record_string("reg",    reg_name);
      recorder.record_string("status", status.name());

      foreach(field_names[idx]) begin
        recorder.record_field(field_names[idx], field_values[idx], field_sizes[idx], UVM_HEX);
      end
    endfunction

    virtual function string convert2string();
      string result = $sformatf("dir: %0s, reg: %0s, status: %0s", kind == UVM_WRITE ? "WRITE" : "READ", reg_name, status.name());

      foreach(field_names[idx]) begin
        result = $sformatf("%0s, %0s: 'h%0h", result, field_names[idx], field_values[idx]);
      end

      return result;
    endfunction

  endclass

`endif
