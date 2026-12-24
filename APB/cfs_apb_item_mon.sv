`ifndef CFS_APB_ITEM_MON_SV
  `define CFS_APB_ITEM_MON_SV

    class cfs_apb_item_mon extends cfs_apb_item_base;

      //Response
      cfs_apb_response response;

      //Lenght, in clock cycles, of the APB transfer
      int unsigned length;

      //Number of clock cycles from the previous item
      int unsigned prev_item_delay;

      `uvm_object_utils(cfs_apb_item_mon)

      function new(string name = "");
        super.new(name);
      endfunction

      //Short text shown in the box of the transaction in the waveform
      virtual function string get_tr_label();
        return $sformatf("%0s addr:%0h data:%0h resp:%0s", dir == CFS_APB_WRITE ? "WRITE" : "READ", addr, data, response == CFS_APB_OKAY ? "OKAY" : "ERR");
      endfunction

      //Function to record the item as a UVM transaction (shown in the waveform)
      virtual function void do_record(uvm_recorder recorder);
        super.do_record(recorder);

        recorder.record_string("dir",            dir == CFS_APB_WRITE ? "WRITE" : "READ");
        recorder.record_field("addr",            addr,            `CFS_APB_MAX_ADDR_WIDTH, UVM_HEX);
        recorder.record_field("data",            data,            `CFS_APB_MAX_DATA_WIDTH, UVM_HEX);
        recorder.record_string("resp",           response.name());
        recorder.record_field("length",          length,          32, UVM_DEC);
        recorder.record_field("prev_item_delay", prev_item_delay, 32, UVM_DEC);
      endfunction

      virtual function string convert2string();
        string result = super.convert2string();

        result = $sformatf("%s, data: %0x, response: %0s, length: %0d, prev_item_delay: %0d",
                           result, data, response.name(), length, prev_item_delay);

        return result;
      endfunction

    endclass

`endif